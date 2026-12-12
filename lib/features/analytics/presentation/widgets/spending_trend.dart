import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../domain/analytics_report.dart';

class SpendingTrend extends StatefulWidget {
  const SpendingTrend({super.key, required this.report});
  final AnalyticsReport report;
  @override
  State<SpendingTrend> createState() => _SpendingTrendState();
}

class _SpendingTrendState extends State<SpendingTrend> {
  final _scroll = ScrollController();
  late int _selected;
  bool _entered = false;
  @override
  void initState() {
    super.initState();
    _selected = widget.report.trend.length - 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _entered = true);
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void didUpdateWidget(covariant SpendingTrend oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report.stats.range.start != widget.report.stats.range.start ||
        oldWidget.report.stats.range.end != widget.report.stats.range.end) {
      _selected = widget.report.trend.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String _label(TrendBucket bucket) =>
      widget.report.aggregation == TrendAggregation.monthly
      ? '${monthLabel(bucket.range.start)} ${bucket.range.start.year}'
      : '${bucket.range.start.day} ${monthLabel(bucket.range.start)}${bucket.range.days > 1 ? '–${bucket.range.end.day} ${monthLabel(bucket.range.end)}' : ''}';
  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final colors = Theme.of(context).colorScheme;
    final maxPaise = report.trend.fold<int>(
      1,
      (value, bucket) => math.max(value, bucket.totalPaise ?? 0),
    );
    final selected = report.trend[_selected.clamp(0, report.trend.length - 1)];
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.short;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1, 2);
    final width = AnalyticsTokens.pointWidth * scale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Spending trend'),
        Text(
          '${report.aggregation.name} totals · ${formatRupees(0)} – ${formatRupees(maxPaise == 1 && report.stats.totalPaise == 0 ? 0 : maxPaise)}',
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: AnalyticsTokens.trendHeight * scale,
          child: ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            itemCount: report.trend.length,
            itemExtent: width,
            itemBuilder: (context, index) {
              final bucket = report.trend[index];
              final label =
                  '${_label(bucket)}. ${bucket.totalPaise == null ? 'Unrecorded' : formatRupees(bucket.totalPaise!)}. ${bucket.knownDays} of ${bucket.range.days} known days';
              return Semantics(
                label: label,
                selected: _selected == index,
                button: true,
                onTap: () => setState(() => _selected = index),
                child: ExcludeSemantics(
                  child: Tooltip(
                    message: label,
                    child: InkWell(
                      borderRadius: AppRadius.control,
                      onTap: () => setState(() => _selected = index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: bucket.totalPaise == null
                                    ? Icon(
                                        Icons.remove,
                                        color: colors.onSurfaceVariant,
                                      )
                                    : bucket.totalPaise == 0
                                    ? Icon(
                                        Icons.check_circle_outline,
                                        color: colors.primary,
                                      )
                                    : AnimatedContainer(
                                        duration: duration,
                                        width: DashboardTokens.barWidth,
                                        height: _entered
                                            ? math.max(
                                                AppSpacing.sm,
                                                bucket.totalPaise! /
                                                    maxPaise *
                                                    AnalyticsTokens.barHeight *
                                                    scale,
                                              )
                                            : 0,
                                        decoration: BoxDecoration(
                                          color: _selected == index
                                              ? colors.primary
                                              : colors.primary.withValues(
                                                  alpha: 0.6,
                                                ),
                                          borderRadius: AppRadius.control,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              _label(bucket),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            Icon(
                              _selected == index
                                  ? Icons.arrow_drop_up
                                  : Icons.circle,
                              size: AppSpacing.md,
                              color: _selected == index
                                  ? colors.primary
                                  : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Text(
            '${formatDate(selected.range.start)}${selected.range.days > 1 ? ' – ${formatDate(selected.range.end)}' : ''}: ${selected.totalPaise == null ? 'Unrecorded · no confirmed amount' : formatRupees(selected.totalPaise!)}\n${selected.knownDays} of ${selected.range.days} days recorded${selected.partial ? ' · Partial coverage' : ''}',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Gaps are missing records, not zero spending. Scroll to inspect earlier dates.',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
