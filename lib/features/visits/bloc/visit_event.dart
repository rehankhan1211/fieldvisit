import 'package:equatable/equatable.dart';

import '../data/models/visit.dart';

sealed class VisitEvent extends Equatable {
  const VisitEvent();

  @override
  List<Object?> get props => [];
}

final class LoadTodayVisits extends VisitEvent {
  const LoadTodayVisits({this.showLoading = true});

  final bool showLoading;

  @override
  List<Object?> get props => [showLoading];
}

final class AddVisitRequested extends VisitEvent {
  const AddVisitRequested({
    required this.shopName,
    required this.outcome,
    required this.notes,
  });

  final String shopName;
  final VisitOutcome outcome;
  final String notes;

  @override
  List<Object?> get props => [shopName, outcome, notes];
}

final class SyncVisitRequested extends VisitEvent {
  const SyncVisitRequested(this.visitId);

  final int visitId;

  @override
  List<Object?> get props => [visitId];
}

final class SyncPendingVisitsRequested extends VisitEvent {
  const SyncPendingVisitsRequested();
}

final class SimulateOfflineToggled extends VisitEvent {
  const SimulateOfflineToggled(this.simulateOffline);

  final bool simulateOffline;

  @override
  List<Object?> get props => [simulateOffline];
}
