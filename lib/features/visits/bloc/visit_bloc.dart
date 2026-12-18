import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/visit_repository.dart';
import 'visit_event.dart';
import 'visit_state.dart';

class VisitBloc extends Bloc<VisitEvent, VisitState> {
  VisitBloc({required VisitRepository repository})
    : _repository = repository,
      super(VisitState(simulateOffline: repository.simulateOffline)) {
    on<LoadTodayVisits>(_onLoadTodayVisits);
    on<AddVisitRequested>(_onAddVisitRequested);
    on<SyncVisitRequested>(_onSyncVisitRequested);
    on<SyncPendingVisitsRequested>(_onSyncPendingVisitsRequested);
    on<SimulateOfflineToggled>(_onSimulateOfflineToggled);
  }

  final VisitRepository _repository;

  Future<void> _onLoadTodayVisits(
    LoadTodayVisits event,
    Emitter<VisitState> emit,
  ) async {
    if (event.showLoading) {
      emit(
        state.copyWith(
          status: VisitViewStatus.loading,
          clearErrorMessage: true,
        ),
      );
    }

    try {
      final visits = await _repository.getTodayVisits();
      emit(
        state.copyWith(
          status: VisitViewStatus.loaded,
          visits: visits,
          clearErrorMessage: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: VisitViewStatus.error,
          errorMessage: 'Could not load visits from local storage.',
        ),
      );
    }
  }

  Future<void> _onAddVisitRequested(
    AddVisitRequested event,
    Emitter<VisitState> emit,
  ) async {
    try {
      await _repository.addVisit(
        shopName: event.shopName,
        outcome: event.outcome,
        notes: event.notes,
      );
      final visits = await _repository.getTodayVisits();
      emit(
        state.copyWith(
          status: VisitViewStatus.loaded,
          visits: visits,
          clearErrorMessage: true,
          feedbackMessage: 'Visit saved locally (Pending Sync).',
          isFeedbackError: false,
          feedbackId: state.feedbackId + 1,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          feedbackMessage: 'Failed to save visit locally. Please try again.',
          isFeedbackError: true,
          feedbackId: state.feedbackId + 1,
        ),
      );
    }
  }

  Future<void> _onSyncVisitRequested(
    SyncVisitRequested event,
    Emitter<VisitState> emit,
  ) async {
    if (state.isSyncingAll || state.syncingIds.contains(event.visitId)) {
      return;
    }

    final updatedSyncing = Set<int>.from(state.syncingIds)..add(event.visitId);
    emit(state.copyWith(syncingIds: updatedSyncing));

    try {
      final updatedVisit = await _repository.syncVisit(event.visitId);
      final visits = await _repository.getTodayVisits();
      final remainingSyncing = Set<int>.from(state.syncingIds)
        ..remove(event.visitId);

      if (updatedVisit == null) {
        emit(
          state.copyWith(
            status: VisitViewStatus.loaded,
            visits: visits,
            syncingIds: remainingSyncing,
            feedbackMessage: 'Visit not found.',
            isFeedbackError: true,
            feedbackId: state.feedbackId + 1,
          ),
        );
        return;
      }

      if (updatedVisit.isSynced) {
        emit(
          state.copyWith(
            status: VisitViewStatus.loaded,
            visits: visits,
            syncingIds: remainingSyncing,
            feedbackMessage: '${updatedVisit.shopName} synced successfully.',
            isFeedbackError: false,
            feedbackId: state.feedbackId + 1,
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: VisitViewStatus.loaded,
            visits: visits,
            syncingIds: remainingSyncing,
            feedbackMessage:
                updatedVisit.lastError ??
                'Sync failed for ${updatedVisit.shopName}. Saved for retry.',
            isFeedbackError: true,
            feedbackId: state.feedbackId + 1,
          ),
        );
      }
    } catch (_) {
      final remainingSyncing = Set<int>.from(state.syncingIds)
        ..remove(event.visitId);
      emit(
        state.copyWith(
          syncingIds: remainingSyncing,
          feedbackMessage: 'Unexpected sync error. Local data is safe.',
          isFeedbackError: true,
          feedbackId: state.feedbackId + 1,
        ),
      );
    }
  }

  Future<void> _onSyncPendingVisitsRequested(
    SyncPendingVisitsRequested event,
    Emitter<VisitState> emit,
  ) async {
    if (state.isSyncingAll) return;

    emit(state.copyWith(isSyncingAll: true));

    try {
      final result = await _repository.syncPendingVisits();
      final visits = await _repository.getTodayVisits();

      final String message;
      final bool isError;
      if (result.syncedCount == 0 && result.failedCount == 0) {
        message = 'All visits are already synced.';
        isError = false;
      } else if (result.failedCount == 0) {
        message =
            'Synced ${result.syncedCount} '
            '${result.syncedCount == 1 ? 'visit' : 'visits'}.';
        isError = false;
      } else if (result.syncedCount == 0) {
        message =
            'Sync failed for ${result.failedCount} '
            '${result.failedCount == 1 ? 'visit' : 'visits'}. '
            'Kept locally for retry.';
        isError = true;
      } else {
        message =
            '${result.syncedCount} synced, ${result.failedCount} failed. '
            'Failed visits kept for retry.';
        isError = true;
      }

      emit(
        state.copyWith(
          status: VisitViewStatus.loaded,
          visits: visits,
          isSyncingAll: false,
          feedbackMessage: message,
          isFeedbackError: isError,
          feedbackId: state.feedbackId + 1,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSyncingAll: false,
          feedbackMessage: 'Batch sync failed. Local visits are preserved.',
          isFeedbackError: true,
          feedbackId: state.feedbackId + 1,
        ),
      );
    }
  }

  void _onSimulateOfflineToggled(
    SimulateOfflineToggled event,
    Emitter<VisitState> emit,
  ) {
    _repository.setSimulateOffline(event.simulateOffline);
    emit(
      state.copyWith(
        simulateOffline: event.simulateOffline,
        feedbackMessage: event.simulateOffline
            ? 'Offline simulation ON — sync attempts will fail.'
            : 'Offline simulation OFF — sync attempts will succeed.',
        isFeedbackError: false,
        feedbackId: state.feedbackId + 1,
      ),
    );
  }
}
