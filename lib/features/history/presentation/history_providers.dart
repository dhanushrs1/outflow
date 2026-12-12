import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../expenses/application/expense_providers.dart';
import '../domain/history_query.dart';

final historyQueryProvider =
    NotifierProvider<HistoryQueryController, HistoryQuery>(
      HistoryQueryController.new,
    );

class HistoryQueryController extends Notifier<HistoryQuery> {
  @override
  HistoryQuery build() => const HistoryQuery();
  void setQuery(HistoryQuery value) => state = value;
}

final historyResultProvider = Provider<AsyncValue<HistoryResult>>((ref) {
  final query = ref.watch(historyQueryProvider);
  final now = ref.watch(appNowProvider);
  return ref
      .watch(expenseLedgerProvider)
      .whenData((ledger) => HistoryResult(ledger, query, now));
});
