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
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DropdownButtonFormField<SpendingPeriod>(
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Period'),
        items: [
          for (final period in SpendingPeriod.values)
            if (analytics ||
                (period != SpendingPeriod.last3Months &&
                    period != SpendingPeriod.last6Months))
              DropdownMenuItem(value: period, child: Text(period.label)),
        ],
        onChanged: (period) async {
          if (period == null) return;
          if (period != SpendingPeriod.custom) {
            onChanged(period, null);
            return;
          }
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(1900),
            lastDate: today,
            initialDateRange: DateTimeRange(start: range.start, end: range.end),
          );
          if (picked != null) {
            onChanged(period, CalendarRange(picked.start, picked.end));
          }
        },
      ),
      const SizedBox(height: AppSpacing.sm),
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
          child: const Text('Change custom range'),
        ),
      Text(
        '${formatDate(range.start)} – ${formatDate(range.end)}',
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ],
  );
}
