import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../utils/date_period.dart';
import '../utils/formatters.dart';

class PeriodSelector extends StatelessWidget {
  const PeriodSelector({
    super.key,
    required this.value,
    required this.range,
    required this.today,
    required this.onChanged,
    this.analytics = false,
  });
  final SpendingPeriod value;
  final CalendarRange range;
  final DateTime today;
  final bool analytics;
  final void Function(SpendingPeriod period, CalendarRange? custom) onChanged;

  Future<void> _pickPeriod(BuildContext context) async {
    final periods = [
      for (final period in SpendingPeriod.values)
        if (analytics ||
            (period != SpendingPeriod.last3Months &&
                period != SpendingPeriod.last6Months))
          period,
    ];
    final selected = await showModalBottomSheet<SpendingPeriod>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                'Select period',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final period in periods)
              ListTile(
                title: Text(period.label),
                trailing: period == value
                    ? Icon(
                        Icons.check_rounded,
                        color: Theme.of(sheetContext).colorScheme.primary,
                      )
                    : null,
                onTap: () => Navigator.pop(sheetContext, period),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    if (selected != SpendingPeriod.custom) {
      onChanged(selected, null);
      return;
    }
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDateRange: DateTimeRange(start: range.start, end: range.end),
    );
    if (picked != null) {
      onChanged(selected, CalendarRange(picked.start, picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Material(
              color: colors.primary,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _pickPeriod(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs + 3,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          value.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: colors.onPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (value == SpendingPeriod.custom)
              TextButton(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(1900),
                    lastDate: today,
                    initialDateRange: DateTimeRange(
                      start: range.start,
                      end: range.end,
                    ),
                  );
                  if (picked != null) {
                    onChanged(value, CalendarRange(picked.start, picked.end));
                  }
                },
                child: const Text('Change range'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${formatDate(range.start)} – ${formatDate(range.end)}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
