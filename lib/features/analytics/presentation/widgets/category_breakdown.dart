import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../../expenses/domain/expense.dart';
import '../../../expenses/presentation/category_style.dart';
import '../../domain/analytics_report.dart';

class CategoryBreakdown extends StatefulWidget {
  const CategoryBreakdown({super.key, required this.report});
  final AnalyticsReport report;
  @override
  State<CategoryBreakdown> createState() => _CategoryBreakdownState();
}

class _CategoryBreakdownState extends State<CategoryBreakdown> {
  ExpenseCategory? _selected;
  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final theme = Theme.of(context);
    final entries = report.categories;
    final selected = entries
        .where((entry) => entry.key == _selected)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Category breakdown'),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AnalyticsTokens.donutSize,
            ),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) => GestureDetector(
                  onTapUp: (details) {
                    final center = Offset(
                      constraints.maxWidth / 2,
                      constraints.maxHeight / 2,
                    );
                    final delta = details.localPosition - center;
                    final radius = constraints.maxWidth * 0.42;
                    if (delta.distance < radius * 0.7 ||
                        delta.distance > radius * 1.15) {
                      return;
                    }
                    final angle =
                        (math.atan2(delta.dy, delta.dx) +
                            math.pi / 2 +
                            math.pi * 2) %
                        (math.pi * 2);
                    var end = 0.0;
                    for (final entry in entries) {
                      end +=
                          entry.totalPaise /
                          report.stats.totalPaise *
                          math.pi *
                          2;
                      if (angle <= end) {
                        setState(() => _selected = entry.key);
                        break;
                      }
                    }
                  },
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: MediaQuery.disableAnimationsOf(context)
                                ? 1
                                : 0,
                            end: 1,
                          ),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : AppMotion.entrance,
                          builder: (context, progress, _) => CustomPaint(
                            painter: _DonutPainter(
                              entries: entries,
                              total: report.stats.totalPaise,
                              brightness: theme.brightness,
                              selected: selected?.key,
                              progress: progress,
                            ),
                          ),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.58,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Total spent',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall,
                            ),
                            Text(
                              formatRupees(report.stats.totalPaise),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelLarge,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (selected != null)
          Semantics(
            liveRegion: true,
            child: Text(
              '${selected.key.label}: ${formatRupees(selected.totalPaise)} · ${formatPercent(selected.percentageBasisPoints)}',
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Semantics(
              selected: selected?.key == entry.key,
              child: InkWell(
                borderRadius: AppRadius.control,
                onTap: () => setState(() => _selected = entry.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            categoryIcon(entry.key),
                            color: categoryColor(entry.key, theme.brightness),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              entry.key.label,
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                          if (selected?.key == entry.key)
                            const Icon(Icons.check_circle_outline),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${formatRupees(entry.totalPaise)} · ${formatPercent(entry.percentageBasisPoints)}',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(
                        value: entry.totalPaise / report.stats.totalPaise,
                        color: categoryColor(entry.key, theme.brightness),
                        backgroundColor: theme.colorScheme.outline,
                        borderRadius: AppRadius.control,
                        minHeight: AppSpacing.sm,
                        semanticsLabel:
                            '${entry.key.label}, ${formatPercent(entry.percentageBasisPoints)} of spending',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.entries,
    required this.total,
    required this.brightness,
    required this.selected,
    required this.progress,
  });
  final List<SpendingBreakdown<ExpenseCategory>> entries;
  final int total;
  final Brightness brightness;
  final ExpenseCategory? selected;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (total == 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.42;
    final rect = Rect.fromCircle(center: center, radius: radius);
    var start = -math.pi / 2;
    for (final entry in entries) {
      final sweep = entry.totalPaise / total * math.pi * 2;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected == entry.key ? radius * 0.27 : radius * 0.2
        ..color = categoryColor(entry.key, brightness);
      canvas.drawArc(
        rect,
        start,
        math.max(0, sweep * progress - 0.015),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.entries != entries ||
      old.total != total ||
      old.brightness != brightness ||
      old.selected != selected ||
      old.progress != progress;
}
