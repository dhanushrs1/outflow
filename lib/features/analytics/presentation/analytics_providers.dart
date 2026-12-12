import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_period.dart';
import '../../expenses/application/expense_providers.dart';
import '../domain/analytics_report.dart';

class AnalyticsQuery {
  const AnalyticsQuery({this.period = SpendingPeriod.thisMonth, this.custom});
  final SpendingPeriod period;
  final CalendarRange? custom;
}

final analyticsQueryProvider =
    NotifierProvider<AnalyticsQueryController, AnalyticsQuery>(
      AnalyticsQueryController.new,
    );

class AnalyticsQueryController extends Notifier<AnalyticsQuery> {
  @override
  AnalyticsQuery build() => const AnalyticsQuery();
  void select(SpendingPeriod period, CalendarRange? custom) =>
      state = AnalyticsQuery(period: period, custom: custom);
}

final analyticsReportProvider = Provider<AsyncValue<AnalyticsReport>>((ref) {
  final query = ref.watch(analyticsQueryProvider);
  final now = ref.watch(appNowProvider);
  return ref
      .watch(expenseLedgerProvider)
      .whenData(
        (ledger) =>
            AnalyticsReport(ledger, query.period, now, custom: query.custom),
      );
});
