import 'package:equatable/equatable.dart';

import '../data/models/visit.dart';

enum VisitViewStatus { initial, loading, loaded, error }

class VisitState extends Equatable {
  const VisitState({
    this.status = VisitViewStatus.initial,
    this.visits = const [],
    this.syncingIds = const {},
    this.isSyncingAll = false,
    this.simulateOffline = false,
    this.errorMessage,
    this.feedbackMessage,
    this.isFeedbackError = false,
    this.feedbackId = 0,
  });

  final VisitViewStatus status;
  final List<Visit> visits;
  final Set<int> syncingIds;
  final bool isSyncingAll;
  final bool simulateOffline;
  final String? errorMessage;
  final String? feedbackMessage;
  final bool isFeedbackError;
  final int feedbackId;

  int get pendingCount =>
      visits.where((v) => v.syncStatus == SyncStatus.pending).length;
  int get syncedCount =>
      visits.where((v) => v.syncStatus == SyncStatus.synced).length;
  int get failedCount =>
      visits.where((v) => v.syncStatus == SyncStatus.failed).length;
  int get unsyncedCount => pendingCount + failedCount;

  bool isVisitSyncing(int? id) => id != null && syncingIds.contains(id);

  VisitState copyWith({
    VisitViewStatus? status,
    List<Visit>? visits,
    Set<int>? syncingIds,
    bool? isSyncingAll,
    bool? simulateOffline,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? feedbackMessage,
    bool? isFeedbackError,
    int? feedbackId,
  }) {
    return VisitState(
      status: status ?? this.status,
      visits: visits ?? this.visits,
      syncingIds: syncingIds ?? this.syncingIds,
      isSyncingAll: isSyncingAll ?? this.isSyncingAll,
      simulateOffline: simulateOffline ?? this.simulateOffline,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      feedbackMessage: feedbackMessage ?? this.feedbackMessage,
      isFeedbackError: isFeedbackError ?? this.isFeedbackError,
      feedbackId: feedbackId ?? this.feedbackId,
    );
  }

  @override
  List<Object?> get props => [
    status,
    visits,
    syncingIds,
    isSyncingAll,
    simulateOffline,
    errorMessage,
    feedbackMessage,
    isFeedbackError,
    feedbackId,
  ];
}
