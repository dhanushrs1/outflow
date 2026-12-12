import '../../../core/widgets/foundation_components.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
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
                          SpendingOverviewCard(summary: data),
                          const SizedBox(height: AppSpacing.md),
                          PeriodSummaryCards(
                            weekPaise: data.weekTotalPaise,
                            monthPaise: data.monthTotalPaise,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          WeeklySpendingChart(
                            days: data.week,
                            today: data.today.date,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          DashboardQuickActions(today: data.today),
                          const SizedBox(height: AppSpacing.xl),
                          if (!data.hasExpenses) ...[
                            const DashboardEmptyHistory(),
                            const SizedBox(height: AppSpacing.xl),
                          ],
                          RecentTransactions(
                            expenses: data.recent,
                            today: data.today.date,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Know where it goes.',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
