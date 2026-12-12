import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../expenses/domain/expense_ledger.dart';
import '../../domain/dashboard_summary.dart';

class SpendingOverviewCard extends StatelessWidget {
  const SpendingOverviewCard({super.key, required this.summary});
  final DashboardSummary summary;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = summary.today;
    final difference = summary.differencePaise;
    final status = switch (day.status) {
      DailySpendingStatus.recorded =>
        '${day.count} ${day.count == 1 ? 'expense' : 'expenses'} recorded today',
      DailySpendingStatus.confirmedZero =>
        'Today is confirmed as zero spending',
      _ => 'No expenses recorded · Day unrecorded',
    };
    final comparison = difference == null
        ? null
        : difference == 0
        ? 'Same recorded spending as yesterday'
        : '${formatRupees(difference.abs())} ${difference > 0 ? 'more' : 'less'} than yesterday';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: DashboardTokens.hero,
        borderRadius: AppRadius.card,
      ),
      child: DefaultTextStyle(
        style: theme.textTheme.bodyMedium!.copyWith(
          color: DashboardTokens.onHero,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.south_west_rounded,
                  color: DashboardTokens.heroMuted,
                  size: AppSpacing.lg,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'TOTAL SPENT TODAY',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: DashboardTokens.heroMuted,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppMotion.short,
              child: Text(
                formatRupees(day.totalPaise),
                key: ValueKey(day.totalPaise),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: DashboardTokens.onHero,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              formatDate(day.date),
              style: const TextStyle(color: DashboardTokens.heroMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: DashboardTokens.onHero.withValues(alpha: 0.08),
                borderRadius: AppRadius.control,
              ),
              child: Text(status),
            ),
            if (comparison != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                comparison,
                style: const TextStyle(color: DashboardTokens.heroMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
