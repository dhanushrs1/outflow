import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../domain/analytics_report.dart';

class PaymentBreakdown extends StatelessWidget {
  const PaymentBreakdown({super.key, required this.report});
  final AnalyticsReport report;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionHeading(title: 'Payment methods'),
      const SizedBox(height: AppSpacing.md),
      for (final entry in report.payments)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.key.label,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text(
                '${formatRupees(entry.totalPaise)} · ${formatPercent(entry.percentageBasisPoints)} · ${entry.count} expenses',
              ),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: entry.totalPaise / report.stats.totalPaise,
                minHeight: AppSpacing.sm,
                borderRadius: AppRadius.control,
                backgroundColor: Theme.of(context).colorScheme.outline,
                semanticsLabel:
                    '${entry.key.label}: ${formatPercent(entry.percentageBasisPoints)}',
              ),
            ],
          ),
        ),
    ],
  );
}

class SpendingInsights extends StatelessWidget {
  const SpendingInsights({super.key, required this.report});
  final AnalyticsReport report;
  @override
  Widget build(BuildContext context) {
    final category = report.categories.firstOrNull;
    final day = report.highestDay;
    final expense = report.largestExpense;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Spending insights'),
        const SizedBox(height: AppSpacing.md),
        if (category != null)
          _Insight(
            title: 'Highest spending category',
            text:
                '${category.key.label} · ${formatPercent(category.percentageBasisPoints)} of recorded spending',
          ),
        if (day != null)
          _Insight(
            title: 'Highest spending day',
            text: '${formatDate(day.key)} · ${formatRupees(day.value)}',
          ),
        if (expense != null)
          _Insight(
            title: 'Largest expense',
            text:
                '${expense.category.label} · ${formatRupees(expense.amountPaise)}',
            onTap: () => context.push('/expense/${expense.id}'),
          ),
        if (report.frequentPayment != null)
          _Insight(
            title: 'Most-used payment method',
            text:
                '${report.frequentPayment!.key.label} · ${report.frequentPayment!.count} expenses',
          ),
        _Insight(
          title: 'Average transaction',
          text: report.stats.averageTransactionPaise == null
              ? 'No expenses in this period'
              : formatRupees(report.stats.averageTransactionPaise!),
        ),
        _Insight(
          title: 'Confirmed no-spend days',
          text: '${report.stats.zeroDates.length} explicitly confirmed days',
        ),
      ],
    );
  }
}

class _Insight extends StatelessWidget {
  const _Insight({required this.title, required this.text, this.onTap});
  final String title;
  final String text;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: InkWell(
      borderRadius: AppRadius.control,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(text, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    ),
  );
}

class RecordingConsistency extends StatelessWidget {
  const RecordingConsistency({super.key, required this.stats});
  final SpendingStats stats;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Recording consistency'),
        const SizedBox(height: AppSpacing.md),
        Text(
          '${formatPercent(stats.coverageBasisPoints)} coverage',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        LinearProgressIndicator(
          value: stats.knownDays / stats.range.days,
          minHeight: AppSpacing.sm,
          backgroundColor: Theme.of(context).colorScheme.outline,
          borderRadius: AppRadius.control,
          semanticsLabel:
              '${formatPercent(stats.coverageBasisPoints)} recording coverage',
        ),
        const SizedBox(height: AppSpacing.md),
        Text('${stats.dayTotals.length} days with spending'),
        Text('${stats.zeroDates.length} confirmed zero-spending days'),
        Text('${stats.unrecordedDays} unrecorded days'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Known days ÷ ${stats.range.days} eligible elapsed days. Future dates are excluded. Coverage measures recording, not spending.',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    ),
  );
}

class PeriodComparisonView extends StatelessWidget {
  const PeriodComparisonView({super.key, required this.report});
  final AnalyticsReport report;
  @override
  Widget build(BuildContext context) {
    final comparison = report.comparison;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Previous period comparison'),
        const SizedBox(height: AppSpacing.md),
        if (comparison == null)
          const Text(
            'Not enough comparable records. Confirmed records are needed in both periods.',
          )
        else ...[
          Text(
            'Current comparable recorded total: ${formatRupees(comparison.current.totalPaise)}',
          ),
          Text(
            '${formatDate(comparison.current.range.start)} – ${formatDate(comparison.current.range.end)}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          Text(
            'Previous recorded total: ${formatRupees(comparison.previous.totalPaise)}',
          ),
          Text(
            '${formatDate(comparison.previous.range.start)} – ${formatDate(comparison.previous.range.end)}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Recorded difference: ${comparison.differencePaise > 0 ? '+' : ''}${formatRupees(comparison.differencePaise)}',
          ),
          Text(
            comparison.differenceBasisPoints == null
                ? 'Percentage unavailable: the previous total is zero.'
                : 'Recorded percentage difference: ${comparison.differenceBasisPoints! > 0 ? '+' : ''}${formatPercent(comparison.differenceBasisPoints!)}',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Coverage: ${formatPercent(comparison.current.coverageBasisPoints)} current · ${formatPercent(comparison.previous.coverageBasisPoints)} previous',
          ),
          if (comparison.incompleteCoverage)
            const Text(
              'Recording coverage is incomplete. These are recorded totals only; missing records do not establish reduced spending.',
            ),
          if (comparison.current.range.days != comparison.previous.range.days)
            const Text(
              'Calendar periods have different lengths; totals cover the dates shown.',
            ),
        ],
      ],
    );
  }
}
