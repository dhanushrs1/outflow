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
  @override
  void initState() {
    super.initState();
    _selected = widget.today;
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

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              const SectionHeading(title: 'This week'),
              Semantics(
                liveRegion: true,
                child: AnimatedSwitcher(
                  duration: duration,
                  child: Container(
                    key: ValueKey('$_selected-${selected.status}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      selected.isComparable
                          ? '${weekdayLabels[selected.date.weekday - 1]} · ${formatRupees(selected.totalPaise)}'
                          : '${weekdayLabels[selected.date.weekday - 1]} · ${selected.statusLabel}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(
              painter: _WeeklyCurvePainter(
                days: widget.days,
                selected: _selected,
                maxPaise: maxPaise,
                lineColor: colors.primary,
                surfaceColor: colors.surface,
                mutedColor: colors.outline,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final minWidth = math.max(
                40.0,
                MediaQuery.textScalerOf(context).scale(26) + AppSpacing.sm,
              );
              final available = (constraints.maxWidth / minWidth).floor().clamp(
                1,
                7,
              );
              final columns = available == 7 ? 7 : math.min(available, 4);
              final width = constraints.maxWidth / columns;
              return Wrap(
                runSpacing: AppSpacing.xs,
                children: widget.days.map((day) {
                  final active = day.date == _selected;
                  final isToday = day.date == widget.today;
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
                        child: InkWell(
                          borderRadius: AppRadius.control,
                          onTap: () => setState(() => _selected = day.date),
                          child: AnimatedContainer(
                            duration: duration,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs + 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: active
                                  ? colors.primaryContainer
                                  : Colors.transparent,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  statusIcon(day.status),
                                  size: 14,
                                  color:
                                      day.status == DailySpendingStatus.recorded
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  weekdayLabels[day.date.weekday - 1],
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: active || isToday
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                    fontWeight: active || isToday
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }
}

class _WeeklyCurvePainter extends CustomPainter {
  _WeeklyCurvePainter({
    required this.days,
    required this.selected,
    required this.maxPaise,
    required this.lineColor,
    required this.surfaceColor,
    required this.mutedColor,
  });
  final List<DailySpending> days;
  final DateTime selected;
  final int maxPaise;
  final Color lineColor;
  final Color surfaceColor;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    const topPad = 14.0;
    const bottomPad = 12.0;
    final usableHeight = math.max(1.0, size.height - topPad - bottomPad);
    final count = days.length;
    final stepX = size.width / count;

    final points = <Offset>[];
    for (var i = 0; i < count; i++) {
      final day = days[i];
      final x = stepX * i + stepX / 2;
      final ratio = day.status == DailySpendingStatus.recorded
          ? (day.totalPaise / maxPaise).clamp(0.0, 1.0)
          : 0.0;
      final y = topPad + usableHeight * (1 - ratio);
      points.add(Offset(x, y));
    }

    final baselinePaint = Paint()
      ..color = mutedColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(stepX / 2, size.height - bottomPad),
      Offset(size.width - stepX / 2, size.height - bottomPad),
      baselinePaint,
    );

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, size.height - bottomPad)
        ..lineTo(points.first.dx, size.height - bottomPad)
        ..close();

      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.28),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(areaPath, areaPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(linePath, strokePaint);
    }

    for (var i = 0; i < count; i++) {
      final day = days[i];
      final pt = points[i];
      final isSelected = day.date == selected;
      final isRecorded = day.status == DailySpendingStatus.recorded;
      if (isSelected) {
        canvas.drawCircle(
          pt,
          8,
          Paint()..color = lineColor.withValues(alpha: 0.2),
        );
      }
      canvas.drawCircle(
        pt,
        isSelected ? 5 : 3.5,
        Paint()..color = isRecorded || isSelected ? lineColor : mutedColor,
      );
      canvas.drawCircle(
        pt,
        isSelected ? 2.2 : 1.5,
        Paint()..color = surfaceColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyCurvePainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.selected != selected ||
      oldDelegate.maxPaise != maxPaise ||
      oldDelegate.lineColor != lineColor;
}

IconData statusIcon(DailySpendingStatus status) => switch (status) {
  DailySpendingStatus.recorded => Icons.circle,
  DailySpendingStatus.confirmedZero => Icons.check_circle_outline_rounded,
  DailySpendingStatus.unrecorded => Icons.remove_rounded,
  DailySpendingStatus.future => Icons.circle_outlined,
};
