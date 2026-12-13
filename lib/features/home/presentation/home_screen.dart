import '../../../core/widgets/foundation_components.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import 'dashboard_providers.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_quick_actions.dart';
import 'widgets/dashboard_states.dart';
import 'widgets/period_summary_cards.dart';
import 'widgets/recent_transactions.dart';
import 'widgets/spending_overview_card.dart';
import 'widgets/weekly_spending_chart.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(dashboardNowProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(dashboardNowProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    return SafeArea(
      bottom: false,
      child: Refreshable(
        onRefresh: () => ref.read(dashboardLedgerProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          key: const PageStorageKey('home-dashboard'),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.contentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashboardHeader(now: now),
                  const SizedBox(height: AppSpacing.lg),
                  summary.when(
                    loading: () => const DashboardLoading(),
                    error: (error, stack) => DashboardError(
                      onRetry: () => ref.invalidate(dashboardLedgerProvider),
                    ),
                    data: (data) => TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
                        end: 1,
                      ),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.entrance,
                      builder: (context, opacity, child) =>
                          Opacity(opacity: opacity, child: child),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final scale = MediaQuery.textScalerOf(context)
                                  .scale(1);
                              final sideBySide =
                                  constraints.maxWidth >= 320 && scale <= 1.25;
                              if (!sideBySide) {
                                return Column(
                                  children: [
                                    SpendingOverviewCard(summary: data),
                                    const SizedBox(height: AppSpacing.md),
                                    PeriodSummaryCards(
                                      weekPaise: data.weekTotalPaise,
                                      monthPaise: data.monthTotalPaise,
                                    ),
                                  ],
                                );
                              }
                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: SpendingOverviewCard(
                                        summary: data,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        children: [
                                          Expanded(
                                            child: _CompactSummaryTile(
                                              label: 'This week',
                                              paise: data.weekTotalPaise,
                                            ),
                                          ),
                                          const SizedBox(height: AppSpacing.sm),
                                          Expanded(
                                            child: _CompactSummaryTile(
                                              label: 'This month',
                                              paise: data.monthTotalPaise,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          if (data.today.count == 0) ...[
                            const SizedBox(height: AppSpacing.md),
                            DashboardQuickActions(today: data.today),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          WeeklySpendingChart(
                            days: data.week,
                            today: data.today.date,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          if (!data.hasExpenses) ...[
                            const DashboardEmptyHistory(),
                            const SizedBox(height: AppSpacing.lg),
                          ] else
                            RecentTransactions(
                              expenses: data.recent,
                              today: data.today.date,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactSummaryTile extends StatelessWidget {
  const _CompactSummaryTile({required this.label, required this.paise});
  final String label;
  final int paise;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.04),
            blurRadius: AppSpacing.md,
            offset: const Offset(0, AppSpacing.xs),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupees(paise),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
