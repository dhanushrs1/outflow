import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/home/presentation/dashboard_providers.dart';

void main() {
  test(
    'clock changes refresh derived windows without reseeding or losing history',
    () async {
      var now = DateTime(2026, 12, 31, 23, 59);
      final repository = DemoExpenseRepository.seeded(now);
      final container = ProviderContainer(
        overrides: [
          dashboardNowProvider.overrideWith((ref) => now),
          expenseRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await container.read(dashboardLedgerProvider.future);
      final before = container.read(dashboardSummaryProvider).requireValue;
      expect(before.today.totalPaise, 85000);
      now = DateTime(2027, 1, 1);
      container.invalidate(dashboardNowProvider);
      final after = container.read(dashboardSummaryProvider).requireValue;
      expect(after.today.status, DailySpendingStatus.unrecorded);
      expect(after.monthTotalPaise, 0);
      expect(after.recent, before.recent);
      expect(after.yesterday.totalPaise, before.today.totalPaise);
      await container
          .read(dashboardLedgerProvider.notifier)
          .confirmZeroToday(now);
      expect(
        container.read(dashboardSummaryProvider).requireValue.today.status,
        DailySpendingStatus.confirmedZero,
      );
      expect((await repository.load()).expenses.length, 9);
    },
  );
}
