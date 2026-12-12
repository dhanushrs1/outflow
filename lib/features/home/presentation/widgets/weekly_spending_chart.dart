import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../../expenses/domain/expense_ledger.dart';

class WeeklySpendingChart extends StatefulWidget {
  const WeeklySpendingChart({
    super.key,
    required this.days,
    required this.today,
  });
  final List<DailySpending> days;
  final DateTime today;
  @override
  State<WeeklySpendingChart> createState() => _WeeklySpendingChartState();
}

class _WeeklySpendingChartState extends State<WeeklySpendingChart> {
  late DateTime _selected;
  bool _entered = false;
  @override
  void initState() {
    super.initState();
    _selected = widget.today;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entered = true);
    });
  }

  @override
  void didUpdateWidget(covariant WeeklySpendingChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.today != widget.today) _selected = widget.today;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maxPaise = widget.days.fold<int>(
      1,
      (value, day) => math.max(value, day.totalPaise),
    );
    final selected = widget.days.firstWhere((day) => day.date == _selected);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.short;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Weekly spending'),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Mon – Sun · Tap a day to inspect',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            // Wrap on narrow or enlarged-text layouts to retain 48px day targets.
            final minWidth = math.max(
              AppSpacing.controlHeight,
              MediaQuery.textScalerOf(context).scale(28) + AppSpacing.md,
            );
            final available = (constraints.maxWidth / minWidth).floor().clamp(
              1,
              7,
            );
            final columns = available == 7 ? 7 : math.min(available, 4);
            final width = constraints.maxWidth / columns;
            return Wrap(
              runSpacing: AppSpacing.md,
              children: widget.days.map((day) {
                final active = day.date == _selected;
                final isToday = day.date == widget.today;
                final recorded = day.status == DailySpendingStatus.recorded;
                final amount = day.isComparable
                    ? formatRupees(day.totalPaise)
                    : 'No confirmed amount';
                final label =
                    '${weekdayLabels[day.date.weekday - 1]}, ${formatDate(day.date)}${isToday ? ', today' : ''}. ${day.statusLabel}. $amount';
                return SizedBox(
                  width: width,
                  child: Semantics(
                    label: label,
                    selected: active,
                    button: true,
                    onTap: () => setState(() => _selected = day.date),
                    child: ExcludeSemantics(
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: AppRadius.control,
                        child: InkWell(
                          borderRadius: AppRadius.control,
                          onTap: () => setState(() => _selected = day.date),
                          child: AnimatedContainer(
                            duration: duration,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.control,
                              color: active
                                  ? colors.primary.withValues(alpha: 0.08)
                                  : Colors.transparent,
                              border: Border.all(
                                color: active
                                    ? colors.primary
                                    : Colors.transparent,
                              ),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: DashboardTokens.chartHeight,
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: recorded
                                        ? AnimatedContainer(
                                            duration: duration,
                                            curve: Curves.easeOutCubic,
                                            width: DashboardTokens.barWidth,
                                            height: _entered
                                                ? math.max(
                                                    AppSpacing.sm,
                                                    day.totalPaise /
                                                        maxPaise *
                                                        DashboardTokens
                                                            .chartHeight,
                                                  )
                                                : 0,
                                            decoration: BoxDecoration(
                                              color: isToday
                                                  ? colors.primary
                                                  : colors.primary.withValues(
                                                      alpha: 0.6,
                                                    ),
                                              borderRadius: AppRadius.control,
                                            ),
                                          )
                                        : Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: AppSpacing.sm,
                                            ),
                                            child: Icon(
                                              statusIcon(day.status),
                                              size: AppSpacing.md,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  weekdayLabels[day.date.weekday - 1],
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isToday
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                    fontWeight: isToday
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  isToday ? 'Today' : '${day.date.day}',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: duration,
            child: Align(
              key: ValueKey('$_selected-${selected.status}'),
              alignment: Alignment.centerLeft,
              child: Text(
                '${formatDate(selected.date)} · ${selected.isComparable ? formatRupees(selected.totalPaise) : selected.statusLabel}${selected.isComparable ? ' · ${selected.statusLabel}' : ''}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            for (final status in DailySpendingStatus.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    statusIcon(status),
                    size: AppSpacing.md,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(switch (status) {
                      DailySpendingStatus.recorded => 'Recorded',
                      DailySpendingStatus.confirmedZero => 'Confirmed zero',
                      DailySpendingStatus.unrecorded => 'Unrecorded',
                      DailySpendingStatus.future => 'Future',
                    }, style: theme.textTheme.labelSmall),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

IconData statusIcon(DailySpendingStatus status) => switch (status) {
  DailySpendingStatus.recorded => Icons.bar_chart_rounded,
  DailySpendingStatus.confirmedZero => Icons.check_circle_outline_rounded,
  DailySpendingStatus.unrecorded => Icons.remove_rounded,
  DailySpendingStatus.future => Icons.circle_outlined,
};
