import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../../expenses/application/expense_providers.dart';
import '../../../expenses/domain/expense_ledger.dart';
import '../../domain/heatmap_calendar.dart';
import 'day_details_sheet.dart';
import '../../../profile/application/preference_providers.dart';

class SpendingHeatmap extends ConsumerStatefulWidget {
  const SpendingHeatmap({super.key});
  @override
  ConsumerState<SpendingHeatmap> createState() => _SpendingHeatmapState();
}

class _SpendingHeatmapState extends ConsumerState<SpendingHeatmap> {
  final _scroll = ScrollController();
  DateTime? _shownDate;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _openDay(DateTime date) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
        ),
        child: DayDetailsSheet(
          date: date,
          onAdd: () {
            Navigator.pop(sheetContext);
            context.go(
              '/add-expense?date=${calendarDate(date).toIso8601String()}',
            );
          },
          onOpenExpense: (id) {
            Navigator.pop(sheetContext);
            context.push('/expense/$id');
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(appNowProvider);
    final state = ref.watch(expenseLedgerProvider);
    final calendar = HeatmapCalendar(now);
    if (_shownDate != calendar.today) {
      _shownDate = calendar.today;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
    final theme = Theme.of(context);
    final pitch =
        HeatmapTokens.pitch *
        MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Spending activity'),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Annual overview · ${formatDate(calendar.range.start)} – ${formatDate(calendar.range.end)}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: calendar.today,
              firstDate: calendar.range.start,
              lastDate: calendar.today,
            );
            if (date != null && mounted) _openDay(date);
          },
          icon: const Icon(Icons.calendar_month_outlined),
          label: const Text('Inspect a date'),
        ),
        state.when(
          loading: () => const LoadingState(),
          error: (error, stack) => const Text('Activity is unavailable.'),
          data: (ledger) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  SizedBox(height: pitch),
                  for (final label in weekdayLabels)
                    SizedBox(
                      height: pitch,
                      child: Center(
                        child: Text(label, style: theme.textTheme.labelSmall),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final week in calendar.weeks)
                        Column(
                          children: [
                            SizedBox(
                              width: pitch,
                              height: pitch,
                              child: Center(
                                child: Text(
                                  week.any((date) => date.day == 1)
                                      ? monthLabel(
                                          week.firstWhere(
                                            (date) => date.day == 1,
                                          ),
                                        )
                                      : '',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ),
                            ),
                            for (final date in week)
                              SizedBox(
                                width: pitch,
                                height: pitch,
                                child: date.isBefore(calendar.range.start)
                                    ? const SizedBox.shrink()
                                    : _HeatmapDay(
                                        thresholds: ref
                                            .watch(expensePreferencesProvider)
                                            .value
                                            .thresholds,
                                        day: ledger.day(date, now),
                                        today: calendar.today,
                                        onTap: () => _openDay(date),
                                      ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            _Legend(
              label: 'Unrecorded',
              color: theme.colorScheme.outline,
              icon: Icons.remove,
            ),
            _Legend(
              label: 'Zero spending',
              color: theme.colorScheme.primary,
              icon: Icons.check_circle_outline,
            ),
            _Legend(
              label: 'Lower spending',
              color: heatmapColor(context, 1),
              icon: Icons.circle,
            ),
            _Legend(
              label: 'Higher spending',
              color: heatmapColor(context, 4),
              icon: Icons.circle,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Intensity shows amount, not a spending score. Future dates are disabled.',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _HeatmapDay extends StatelessWidget {
  const _HeatmapDay({
    required this.day,
    required this.today,
    required this.onTap,
    required this.thresholds,
  });
  final DailySpending day;
  final SpendingThresholds thresholds;
  final DateTime today;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final level = thresholds.intensity(day.totalPaise);
    final zero = day.status == DailySpendingStatus.confirmedZero;
    final future = day.status == DailySpendingStatus.future;
    final label =
        '${formatDate(day.date)}. ${day.statusLabel}${day.isComparable ? '. ${formatRupees(day.totalPaise)}' : ''}${level > 0 ? '. Intensity $level of 4' : ''}';
    return Semantics(
      label: label,
      button: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.control,
            child: Center(
              child: Container(
                width: HeatmapTokens.cell,
                height: HeatmapTokens.cell,
                decoration: BoxDecoration(
                  color: day.status == DailySpendingStatus.recorded
                      ? heatmapColor(context, level)
                      : future
                      ? colors.surface
                      : zero
                      ? colors.surface
                      : colors.outline,
                  borderRadius: AppRadius.control,
                  border: Border.all(
                    color: day.date == today
                        ? colors.onSurface
                        : zero
                        ? colors.primary
                        : future
                        ? colors.outline
                        : Colors.transparent,
                    width: day.date == today || zero ? 2 : 1,
                  ),
                ),
                child: zero
                    ? Icon(
                        Icons.check,
                        size: AppSpacing.md,
                        color: colors.primary,
                      )
                    : future
                    ? Icon(
                        Icons.close,
                        size: AppSpacing.sm,
                        color: colors.onSurfaceVariant,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.color, required this.icon});
  final String label;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: color, size: AppSpacing.md),
      const SizedBox(width: AppSpacing.xs),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.labelSmall),
      ),
    ],
  );
}

Color heatmapColor(BuildContext context, int level) =>
    (Theme.of(context).brightness == Brightness.dark
    ? HeatmapTokens.dark
    : HeatmapTokens.light)[(level - 1).clamp(0, 3)];
