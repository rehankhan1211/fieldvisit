import 'dart:async';

import 'package:fieldvisit/features/visits/data/fake_sync_service.dart';
import 'package:fieldvisit/features/visits/data/models/visit.dart';
import 'package:fieldvisit/features/visits/data/visit_database.dart';
import 'package:fieldvisit/features/visits/data/visit_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _RecordingSyncService implements SyncService {
  _RecordingSyncService({required this.handler, this.simulateOffline = false});

  final Future<DateTime> Function(Visit visit) handler;
  final List<int> syncedIds = [];

  @override
  bool simulateOffline;

  @override
  Future<DateTime> syncVisit(Visit visit) {
    syncedIds.add(visit.id!);
    return handler(visit);
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('VisitRepository synchronization & retry', () {
    late VisitDatabase database;
    late DateTime fixedNow;

    setUp(() {
      fixedNow = DateTime(2026, 12, 19, 10, 30);
      database = VisitDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('saves new visits locally with Pending status', () async {
      final syncService = FakeSyncService(
        delay: Duration.zero,
        clock: () => fixedNow,
      );
      final repository = VisitRepository(
        localDataSource: database,
        syncService: syncService,
        clock: () => fixedNow,
      );

      final saved = await repository.addVisit(
        shopName: 'Sunrise Mart',
        outcome: VisitOutcome.orderPlaced,
        notes: 'Ordered 12 boxes',
      );

      expect(saved.id, isNotNull);
      expect(saved.syncStatus, SyncStatus.pending);

      final todayVisits = await repository.getTodayVisits();
      expect(todayVisits, hasLength(1));
      expect(todayVisits.first.shopName, 'Sunrise Mart');
      expect(todayVisits.first.outcome, VisitOutcome.orderPlaced);
      expect(todayVisits.first.notes, 'Ordered 12 boxes');
      expect(todayVisits.first.syncStatus, SyncStatus.pending);
    });

    test(
      'preserves visit on failure, retries successfully, and prevents duplicate sync',
      () async {
        final fakeSync = FakeSyncService(
          simulateOffline: true,
          delay: Duration.zero,
          clock: () => fixedNow.add(const Duration(minutes: 5)),
        );
        final recordingSync = _RecordingSyncService(
          handler: fakeSync.syncVisit,
          simulateOffline: true,
        );
        final repository = VisitRepository(
          localDataSource: database,
          syncService: recordingSync,
          clock: () => fixedNow,
        );

        final saved = await repository.addVisit(
          shopName: 'Green Valley Store',
          outcome: VisitOutcome.followUpNeeded,
          notes: 'Owner asked to call Friday',
        );

        // 1. First sync attempt fails while offline.
        final failed = await repository.syncVisit(saved.id!);
        expect(failed, isNotNull);
        expect(failed!.syncStatus, SyncStatus.failed);
        expect(failed.lastError, isNotNull);
        expect(failed.shopName, 'Green Valley Store');
        expect(failed.notes, 'Owner asked to call Friday');
        expect(recordingSync.syncedIds, [saved.id]);

        // Record remains in unsynced list for retry.
        final unsyncedAfterFailure = await database.getUnsyncedVisits();
        expect(unsyncedAfterFailure.map((v) => v.id), [saved.id]);

        // 2. Network returns; manual retry succeeds and clears error.
        fakeSync.simulateOffline = false;
        final batchResult = await repository.syncPendingVisits();
        expect(
          batchResult,
          const BatchSyncResult(syncedCount: 1, failedCount: 0, skippedCount: 0),
        );
        expect(recordingSync.syncedIds, [saved.id, saved.id]);

        final reloaded = await database.getVisitById(saved.id!);
        expect(reloaded!.syncStatus, SyncStatus.synced);
        expect(reloaded.lastSyncedAt, isNotNull);
        expect(reloaded.lastError, isNull);

        // 3. Re-running single or batch sync does not re-upload already-synced visit.
        final secondSingleAttempt = await repository.syncVisit(saved.id!);
        expect(secondSingleAttempt!.syncStatus, SyncStatus.synced);

        final secondBatch = await repository.syncPendingVisits();
        expect(
          secondBatch,
          const BatchSyncResult(syncedCount: 0, failedCount: 0, skippedCount: 0),
        );
        expect(recordingSync.syncedIds, hasLength(2));
      },
    );

    test('guards against concurrent duplicate sync calls', () async {
      final completer = Completer<DateTime>();
      final recordingSync = _RecordingSyncService(
        handler: (_) => completer.future,
      );
      final repository = VisitRepository(
        localDataSource: database,
        syncService: recordingSync,
        clock: () => fixedNow,
      );

      final saved = await repository.addVisit(
        shopName: 'Metro Corner',
        outcome: VisitOutcome.shopClosed,
      );

      final firstCall = repository.syncVisit(saved.id!);
      final secondCall = repository.syncVisit(saved.id!);

      // Let first call enter in-flight state and complete.
      await Future<void>.delayed(const Duration(milliseconds: 10));
      completer.complete(fixedNow.add(const Duration(minutes: 2)));

      final results = await Future.wait([firstCall, secondCall]);

      expect(recordingSync.syncedIds, [saved.id]);
      expect(results.first!.syncStatus, SyncStatus.synced);
    });

    test('getTodayVisits excludes visits from previous days', () async {
      final yesterday = fixedNow.subtract(const Duration(days: 1));
      await database.insertVisit(
        Visit(
          shopName: 'Yesterday Shop',
          outcome: VisitOutcome.noOrder,
          createdAt: yesterday,
        ),
      );

      final repository = VisitRepository(
        localDataSource: database,
        syncService: FakeSyncService(delay: Duration.zero),
        clock: () => fixedNow,
      );
      await repository.addVisit(
        shopName: 'Today Shop',
        outcome: VisitOutcome.orderPlaced,
      );

      final todayVisits = await repository.getTodayVisits();
      expect(todayVisits.map((v) => v.shopName), ['Today Shop']);
    });
  });
}
