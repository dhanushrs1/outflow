import '../../../core/config/app_config.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/foundation_components.dart';
import '../../../core/widgets/period_selector.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/domain/expense_ledger.dart';
import 'analytics_providers.dart';
import 'widgets/analytics_details.dart';
import 'widgets/analytics_overview.dart';
import 'widgets/category_breakdown.dart';
import 'widgets/spending_trend.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(appNowProvider);
    final query = ref.watch(analyticsQueryProvider);
    final state = ref.watch(analyticsReportProvider);
    return ScreenContainer(
      title: 'Analytics',
      description: ref.watch(appConfigProvider).preview
          ? 'Understand your recorded spending.\nIn-memory demo · Sample and manually entered records.'
          : 'Understand your recorded spending.',
      onRefresh: () => ref.read(expenseLedgerProvider.notifier).refresh(),
      children: [
        state.when(
          loading: () => const LoadingState(),
          error: (error, stack) => ErrorState(
            message: 'Could not reach your expenses. Check your internet connection and try again.',
            onRetry: () => ref.invalidate(expenseLedgerProvider),
          ),
          data: (report) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PeriodSelector(
                value: query.period,
                range: report.stats.range,
                today: calendarDate(now),
                analytics: true,
                onChanged: (period, range) => ref
                    .read(analyticsQueryProvider.notifier)
                    .select(period, range),
              ),
              const SizedBox(height: AppSpacing.xl),
              AnalyticsOverview(stats: report.stats),
              const SizedBox(height: AppSpacing.xl),
              if (report.stats.expenses.isEmpty) ...[
                const EmptyState(
                  icon: Icons.insights_outlined,
                  title: 'No spending to analyze',
                  message: 'Record an expense or choose another period. Confirmed zero days still count toward recording coverage.',
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Add expense',
                  onPressed: () => context.go('/add-expense'),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
              SpendingTrend(report: report),
              const SizedBox(height: AppSpacing.xl),
              if (report.stats.totalPaise > 0) ...[
                CategoryBreakdown(report: report),
                const SizedBox(height: AppSpacing.xl),
                PaymentBreakdown(report: report),
                const SizedBox(height: AppSpacing.xl),
              ],
              SpendingInsights(report: report),
              const SizedBox(height: AppSpacing.xl),
              PeriodComparisonView(report: report),
              const SizedBox(height: AppSpacing.xl),
              RecordingConsistency(stats: report.stats),
            ],
          ),
        ),
      ],
    );
  }
}
