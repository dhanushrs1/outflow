import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../domain/analytics_report.dart';

class AnalyticsOverview extends StatelessWidget {
  const AnalyticsOverview({super.key, required this.stats});
  final SpendingStats stats;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('RECORDED SPENDING'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          formatRupees(stats.totalPaise),
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('${stats.expenses.length} expenses'),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.md,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(child: Text('Average per recorded day')),
                    IconButton(
                      tooltip: 'Average uses spending days and confirmed zero-spending days only. Unrecorded and future days are excluded.',
                      icon: const Icon(Icons.info_outline, size: AppSpacing.md),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Average per recorded day'),
                          content: const Text(
                            'Recorded spending divided by days with expenses plus confirmed zero-spending days. Unrecorded and future days are excluded.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Got it'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  stats.averageDayPaise == null
                      ? '—'
                      : formatRupees(stats.averageDayPaise!),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Average transaction'),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  stats.averageTransactionPaise == null
                      ? '—'
                      : formatRupees(stats.averageTransactionPaise!),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
