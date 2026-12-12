import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../expenses/application/expense_providers.dart';
import '../domain/dashboard_summary.dart';

export '../../expenses/application/expense_providers.dart'
    show expenseRepositoryProvider;

// Preserve the dashboard's public provider names while sharing the application ledger.
final dashboardNowProvider = appNowProvider;
final dashboardLedgerProvider = expenseLedgerProvider;
final dashboardSummaryProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  final now = ref.watch(appNowProvider);
  return ref
      .watch(expenseLedgerProvider)
      .whenData((ledger) => DashboardSummary(ledger, now));
});
