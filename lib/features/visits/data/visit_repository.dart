import 'package:equatable/equatable.dart';

import 'fake_sync_service.dart';
import 'models/visit.dart';
import 'visit_database.dart';

class BatchSyncResult extends Equatable {
  const BatchSyncResult({
    required this.syncedCount,
    required this.failedCount,
    required this.skippedCount,
  });

  final int syncedCount;
  final int failedCount;
  final int skippedCount;

  @override
  List<Object?> get props => [syncedCount, failedCount, skippedCount];
}

class VisitRepository {
  VisitRepository({
    required this._localDataSource,
    required this._syncService,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VisitLocalDataSource _localDataSource;
  final SyncService _syncService;
  final DateTime Function() _clock;

  final Set<int> _inFlightIds = <int>{};

  bool get simulateOffline => _syncService.simulateOffline;

  void setSimulateOffline(bool value) {
    _syncService.simulateOffline = value;
  }

  Future<List<Visit>> getTodayVisits() {
    return _localDataSource.getVisitsForDate(_clock());
  }

  /// Saves a visit to SQLite immediately with [SyncStatus.pending].
  Future<Visit> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    String notes = '',
  }) {
    final visit = Visit(
      shopName: shopName.trim(),
      outcome: outcome,
      notes: notes.trim(),
      createdAt: _clock(),
      syncStatus: SyncStatus.pending,
    );
    return _localDataSource.insertVisit(visit);
  }

  /// Attempts to sync a single visit.
  ///
  /// - Already-synced visits are skipped to avoid duplicate synchronization.
  /// - Concurrent attempts for the same visit ID are ignored.
  /// - On failure, the local visit data is preserved and marked [SyncStatus.failed]
  ///   so it remains eligible for manual retry.
  Future<Visit?> syncVisit(int id) async {
    final existing = await _localDataSource.getVisitById(id);
    if (existing == null) return null;

    if (existing.isSynced || _inFlightIds.contains(id)) {
      return existing;
    }

    _inFlightIds.add(id);
    try {
      final syncedAt = await _syncService.syncVisit(existing);
      await _localDataSource.updateSyncState(
        id: id,
        syncStatus: SyncStatus.synced,
        lastSyncedAt: syncedAt,
        lastError: null,
      );
      return existing.copyWith(
        syncStatus: SyncStatus.synced,
        lastSyncedAt: syncedAt,
        clearLastError: true,
      );
    } on SyncException catch (error) {
      await _localDataSource.updateSyncState(
        id: id,
        syncStatus: SyncStatus.failed,
        lastSyncedAt: existing.lastSyncedAt,
        lastError: error.message,
      );
      return existing.copyWith(
        syncStatus: SyncStatus.failed,
        lastError: error.message,
      );
    } catch (_) {
      const message = 'Sync failed. Please try again.';
      await _localDataSource.updateSyncState(
        id: id,
        syncStatus: SyncStatus.failed,
        lastSyncedAt: existing.lastSyncedAt,
        lastError: message,
      );
      return existing.copyWith(
        syncStatus: SyncStatus.failed,
        lastError: message,
      );
    } finally {
      _inFlightIds.remove(id);
    }
  }

  /// Retries all visits whose status is [SyncStatus.pending] or [SyncStatus.failed].
  Future<BatchSyncResult> syncPendingVisits() async {
    final unsynced = await _localDataSource.getUnsyncedVisits();

    var syncedCount = 0;
    var failedCount = 0;
    var skippedCount = 0;

    for (final visit in unsynced) {
      final id = visit.id;
      if (id == null || visit.isSynced || _inFlightIds.contains(id)) {
        skippedCount++;
        continue;
      }

      final updated = await syncVisit(id);
      if (updated == null) {
        skippedCount++;
      } else if (updated.isSynced) {
        syncedCount++;
      } else {
        failedCount++;
      }
    }

    return BatchSyncResult(
      syncedCount: syncedCount,
      failedCount: failedCount,
      skippedCount: skippedCount,
    );
  }
}
