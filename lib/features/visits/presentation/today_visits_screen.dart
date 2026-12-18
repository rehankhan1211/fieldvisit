import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/visit_bloc.dart';
import '../bloc/visit_event.dart';
import '../bloc/visit_state.dart';
import 'log_visit_screen.dart';
import 'widgets/visit_card.dart';

class TodayVisitsScreen extends StatelessWidget {
  const TodayVisitsScreen({super.key});

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formattedToday() {
    final now = DateTime.now();
    return '${now.day} ${_months[now.month - 1]} ${now.year}';
  }

  Future<void> _openLogVisit(BuildContext context) async {
    final bloc = context.read<VisitBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BlocProvider.value(value: bloc, child: const LogVisitScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocListener<VisitBloc, VisitState>(
      listenWhen: (previous, current) =>
          previous.feedbackId != current.feedbackId &&
          current.feedbackMessage != null,
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(state.feedbackMessage!),
            backgroundColor: state.isFeedbackError ? colors.error : null,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: BlocBuilder<VisitBloc, VisitState>(
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Today's Visits"),
                  Text(
                    _formattedToday(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    selected: state.simulateOffline,
                    onSelected: (selected) {
                      context.read<VisitBloc>().add(
                        SimulateOfflineToggled(selected),
                      );
                    },
                    avatar: Icon(
                      state.simulateOffline ? Icons.wifi_off : Icons.wifi,
                      size: 16,
                    ),
                    label: Text(state.simulateOffline ? 'Offline' : 'Online'),
                    selectedColor: colors.errorContainer,
                    showCheckmark: false,
                    tooltip: 'Simulate offline mode for sync testing',
                  ),
                ),
              ],
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    if (state.simulateOffline)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.wifi_off,
                              size: 18,
                              color: Color(0xFF92400E),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Offline simulation enabled. New visits save locally; sync attempts will fail.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFF78350F),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (state.status == VisitViewStatus.loaded &&
                        state.visits.isNotEmpty)
                      _SummaryBar(state: state),
                    Expanded(child: _buildBody(context, state)),
                  ],
                ),
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _openLogVisit(context),
              icon: const Icon(Icons.add),
              label: const Text('Log Visit'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, VisitState state) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (state.status == VisitViewStatus.initial ||
        state.status == VisitViewStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == VisitViewStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: colors.error),
              const SizedBox(height: 12),
              Text(
                state.errorMessage ?? 'Something went wrong.',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    context.read<VisitBloc>().add(const LoadTodayVisits()),
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.visits.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          context.read<VisitBloc>().add(
            const LoadTodayVisits(showLoading: false),
          );
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.sizeOf(context).height * 0.16),
            Icon(Icons.storefront_outlined, size: 64, color: colors.outline),
            const SizedBox(height: 16),
            Text(
              'No visits logged today',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Log a shop visit anytime—even without internet. Visits are stored locally and can be synced later.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: FilledButton.icon(
                onPressed: () => _openLogVisit(context),
                icon: const Icon(Icons.add),
                label: const Text('Log First Visit'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        context.read<VisitBloc>().add(
          const LoadTodayVisits(showLoading: false),
        );
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: state.visits.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final visit = state.visits[index];
          return VisitCard(
            visit: visit,
            isSyncing: state.isVisitSyncing(visit.id),
            isBatchSyncing: state.isSyncingAll,
            onRetrySync: visit.id == null
                ? null
                : () => context.read<VisitBloc>().add(
                    SyncVisitRequested(visit.id!),
                  ),
          );
        },
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.state});

  final VisitState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          _CountChip(
            label: 'Pending',
            count: state.pendingCount,
            color: const Color(0xFF92400E),
            background: const Color(0xFFFEF3C7),
          ),
          const SizedBox(width: 8),
          _CountChip(
            label: 'Synced',
            count: state.syncedCount,
            color: const Color(0xFF166534),
            background: const Color(0xFFDCFCE7),
          ),
          const SizedBox(width: 8),
          _CountChip(
            label: 'Failed',
            count: state.failedCount,
            color: colors.error,
            background: colors.errorContainer,
          ),
          const Spacer(),
          if (state.unsyncedCount > 0)
            FilledButton.tonalIcon(
              onPressed: state.isSyncingAll || state.syncingIds.isNotEmpty
                  ? null
                  : () => context.read<VisitBloc>().add(
                      const SyncPendingVisitsRequested(),
                    ),
              icon: state.isSyncingAll
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync, size: 18),
              label: Text(
                state.isSyncingAll
                    ? 'Syncing...'
                    : 'Sync (${state.unsyncedCount})',
              ),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: theme.textTheme.labelMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
    required this.background,
  });

  final String label;
  final int count;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count $label',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
