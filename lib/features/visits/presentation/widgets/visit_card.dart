import 'package:material_ui/material_ui.dart';

import '../../data/models/visit.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({
    super.key,
    required this.visit,
    required this.isSyncing,
    required this.isBatchSyncing,
    this.onRetrySync,
  });

  final Visit visit;
  final bool isSyncing;
  final bool isBatchSyncing;
  final VoidCallback? onRetrySync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusStyle = _statusStyleFor(visit.syncStatus, colors);

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    visit.shopName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _StatusBadge(
                  label: visit.syncStatus.label,
                  icon: statusStyle.icon,
                  foreground: statusStyle.foreground,
                  background: statusStyle.background,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  _outcomeIcon(visit.outcome),
                  size: 16,
                  color: colors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  visit.outcome.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.access_time,
                  size: 14,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  _formatTime(visit.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (visit.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                visit.notes,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ],
            if (visit.syncStatus == SyncStatus.failed &&
                visit.lastError != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, size: 16, color: colors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        visit.lastError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (visit.isUnsynced) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: isSyncing
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Syncing...',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      )
                    : TextButton.icon(
                        onPressed: isBatchSyncing ? null : onRetrySync,
                        icon: Icon(
                          visit.syncStatus == SyncStatus.failed
                              ? Icons.refresh
                              : Icons.cloud_upload_outlined,
                          size: 18,
                        ),
                        label: Text(
                          visit.syncStatus == SyncStatus.failed
                              ? 'Retry Sync'
                              : 'Sync Now',
                        ),
                      ),
              ),
            ] else if (visit.lastSyncedAt != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    Icons.done_all,
                    size: 14,
                    color: statusStyle.foreground,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Synced at ${_formatTime(visit.lastSyncedAt!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  _StatusStyle _statusStyleFor(SyncStatus status, ColorScheme colors) {
    return switch (status) {
      SyncStatus.synced => const _StatusStyle(
        icon: Icons.check_circle_outline,
        foreground: Color(0xFF166534),
        background: Color(0xFFDCFCE7),
      ),
      SyncStatus.pending => const _StatusStyle(
        icon: Icons.schedule,
        foreground: Color(0xFF92400E),
        background: Color(0xFFFEF3C7),
      ),
      SyncStatus.failed => _StatusStyle(
        icon: Icons.sync_problem,
        foreground: colors.error,
        background: colors.errorContainer,
      ),
    };
  }

  IconData _outcomeIcon(VisitOutcome outcome) {
    return switch (outcome) {
      VisitOutcome.orderPlaced => Icons.shopping_bag_outlined,
      VisitOutcome.followUpNeeded => Icons.event_repeat,
      VisitOutcome.shopClosed => Icons.store_outlined,
      VisitOutcome.noOrder => Icons.remove_circle_outline,
    };
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusStyle {
  const _StatusStyle({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
}
