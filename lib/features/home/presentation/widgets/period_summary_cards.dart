import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';

class PeriodSummaryCards extends StatelessWidget {
  const PeriodSummaryCards({
    super.key,
    required this.weekPaise,
    required this.monthPaise,
  });
  final int weekPaise;
  final int monthPaise;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final sideBySide =
          constraints.maxWidth >=
          DashboardTokens.summaryMinWidth * 2 * scale + AppSpacing.md;
      final width = sideBySide
          ? (constraints.maxWidth - AppSpacing.md) / 2
          : constraints.maxWidth;
      return Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [
          SizedBox(
            width: width,
            child: _Summary(
              label: 'This week',
              paise: weekPaise,
              icon: Icons.date_range_outlined,
            ),
          ),
          SizedBox(
            width: width,
            child: _Summary(
              label: 'This month',
              paise: monthPaise,
              icon: Icons.calendar_month_outlined,
            ),
          ),
        ],
      );
    },
  );
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.label,
    required this.paise,
    required this.icon,
  });
  final String label;
  final int paise;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: AppRadius.control,
            ),
            child: Icon(
              icon,
              color: theme.colorScheme.onPrimaryContainer,
              size: AppSpacing.lg,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(formatRupees(paise), style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}
