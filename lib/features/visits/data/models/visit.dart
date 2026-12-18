import 'package:equatable/equatable.dart';

enum SyncStatus {
  pending('pending', 'Pending'),
  synced('synced', 'Synced'),
  failed('failed', 'Failed');

  const SyncStatus(this.storageValue, this.label);

  final String storageValue;
  final String label;

  bool get canRetry => this != SyncStatus.synced;

  static SyncStatus fromStorage(String value) {
    return SyncStatus.values.firstWhere(
      (status) => status.storageValue == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

enum VisitOutcome {
  orderPlaced('order_placed', 'Order Placed'),
  followUpNeeded('follow_up_needed', 'Follow-up Needed'),
  shopClosed('shop_closed', 'Shop Closed'),
  noOrder('no_order', 'No Order');

  const VisitOutcome(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static VisitOutcome fromStorage(String value) {
    return VisitOutcome.values.firstWhere(
      (outcome) => outcome.storageValue == value,
      orElse: () => VisitOutcome.followUpNeeded,
    );
  }
}

class Visit extends Equatable {
  const Visit({
    this.id,
    required this.shopName,
    required this.outcome,
    this.notes = '',
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.lastSyncedAt,
    this.lastError,
  });

  final int? id;
  final String shopName;
  final VisitOutcome outcome;
  final String notes;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final DateTime? lastSyncedAt;
  final String? lastError;

  bool get isSynced => syncStatus == SyncStatus.synced;
  bool get isUnsynced => syncStatus.canRetry;

  Visit copyWith({
    int? id,
    String? shopName,
    VisitOutcome? outcome,
    String? notes,
    DateTime? createdAt,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    String? lastError,
    bool clearLastError = false,
  }) {
    return Visit(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : (lastSyncedAt ?? this.lastSyncedAt),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'shop_name': shopName,
      'outcome': outcome.storageValue,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'sync_status': syncStatus.storageValue,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'last_error': lastError,
    };
  }

  factory Visit.fromMap(Map<String, Object?> map) {
    final lastSyncedRaw = map['last_synced_at'] as String?;
    return Visit(
      id: map['id'] as int?,
      shopName: map['shop_name'] as String,
      outcome: VisitOutcome.fromStorage(map['outcome'] as String),
      notes: (map['notes'] as String?) ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
      syncStatus: SyncStatus.fromStorage(map['sync_status'] as String),
      lastSyncedAt: lastSyncedRaw != null
          ? DateTime.parse(lastSyncedRaw)
          : null,
      lastError: map['last_error'] as String?,
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopName,
    outcome,
    notes,
    createdAt,
    syncStatus,
    lastSyncedAt,
    lastError,
  ];
}
