import 'package:fieldvisit/features/visits/data/fake_sync_service.dart';
import 'package:fieldvisit/features/visits/data/models/visit.dart';
import 'package:fieldvisit/features/visits/data/visit_database.dart';
import 'package:fieldvisit/features/visits/data/visit_repository.dart';
import 'package:fieldvisit/main.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryVisitDataSource implements VisitLocalDataSource {
  final List<Visit> _visits = [];
  int _nextId = 1;

  @override
  Future<Visit?> getVisitById(int id) async {
    for (final visit in _visits) {
      if (visit.id == id) return visit;
    }
    return null;
  }

  @override
  Future<List<Visit>> getUnsyncedVisits() async {
    return _visits.where((visit) => visit.isUnsynced).toList();
  }

  @override
  Future<List<Visit>> getVisitsForDate(DateTime date) async {
    return _visits
        .where(
          (visit) =>
              visit.createdAt.year == date.year &&
              visit.createdAt.month == date.month &&
              visit.createdAt.day == date.day,
        )
        .toList();
  }

  @override
  Future<Visit> insertVisit(Visit visit) async {
    final saved = visit.copyWith(id: _nextId++);
    _visits.insert(0, saved);
    return saved;
  }

  @override
  Future<void> updateSyncState({
    required int id,
    required SyncStatus syncStatus,
    DateTime? lastSyncedAt,
    String? lastError,
  }) async {
    final index = _visits.indexWhere((visit) => visit.id == id);
    if (index == -1) return;
    _visits[index] = _visits[index].copyWith(
      syncStatus: syncStatus,
      lastSyncedAt: lastSyncedAt,
      lastError: lastError,
      clearLastError: lastError == null,
    );
  }
}

void main() {
  testWidgets('renders empty state and navigates to Log a Visit screen', (
    tester,
  ) async {
    final repository = VisitRepository(
      localDataSource: _InMemoryVisitDataSource(),
      syncService: FakeSyncService(delay: Duration.zero),
    );

    await tester.pumpWidget(FieldVisitApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text("Today's Visits"), findsOneWidget);
    expect(find.text('No visits logged today'), findsOneWidget);

    await tester.tap(find.text('Log Visit'));
    await tester.pumpAndSettle();

    expect(find.text('Log a Visit'), findsOneWidget);
    expect(find.text('Save Visit'), findsOneWidget);
  });
}
