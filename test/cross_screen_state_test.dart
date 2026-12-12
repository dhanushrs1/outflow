import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:outflow/core/utils/date_period.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/home/presentation/dashboard_providers.dart';
import 'package:outflow/features/history/presentation/history_providers.dart';
import 'package:outflow/features/history/domain/heatmap_calendar.dart';
import 'package:outflow/features/analytics/presentation/analytics_providers.dart';

void main() {
  test('create, move/edit, delete, zero confirm/remove synchronize every derived view', () async {
    final now = DateTime(2026, 12, 12, 18);
    final earlier = DateTime(2026, 12, 10);
    final container = ProviderContainer(
      overrides: [
        appNowProvider.overrideWithValue(now),
        expenseRepositoryProvider.overrideWithValue(
          DemoExpenseRepository(ExpenseLedger(zeroDays: [now, earlier])),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(expenseLedgerProvider.future);
    final controller = container.read(expenseLedgerProvider.notifier);
    ExpenseDraft draft(
      int amount,
      DateTime date,
      ExpenseCategory category,
      PaymentMethod payment,
    ) => ExpenseDraft(
      amountPaise: amount,
      category: category,
      paymentMethod: payment,
      date: date,
    );
    await controller.create(
      draft(25000, now, ExpenseCategory.food, PaymentMethod.upi),
    );
    expect(
      container.read(dashboardSummaryProvider).requireValue.today.totalPaise,
      25000,
    );
    expect(
      container.read(historyResultProvider).requireValue.totalPaise,
      25000,
    );
    expect(
      container.read(analyticsReportProvider).requireValue.stats.totalPaise,
      25000,
    );
    final id = container
        .read(expenseLedgerProvider)
        .requireValue
        .expenses
        .single
        .id;
    await controller.updateExpense(
      id,
      draft(75000, earlier, ExpenseCategory.travel, PaymentMethod.bankTransfer),
    );
    final ledger = container.read(expenseLedgerProvider).requireValue;
    expect(ledger.zeroDays, isEmpty);
    expect(ledger.day(now, now).status, DailySpendingStatus.unrecorded);
    expect(
      spendingThresholds.intensity(ledger.day(earlier, now).totalPaise),
      3,
    );
    expect(
      container.read(dashboardSummaryProvider).requireValue.today.totalPaise,
      0,
    );
    expect(
      container.read(historyResultProvider).requireValue.totalPaise,
      75000,
    );
    final report = container.read(analyticsReportProvider).requireValue;
    expect(report.categories.single.key, ExpenseCategory.travel);
    expect(report.payments.single.key, PaymentMethod.bankTransfer);
    expect(report.stats.averageDayPaise, 75000);
    await controller.delete(id);
    expect(
      container.read(historyResultProvider).requireValue.expenses,
      isEmpty,
    );
    expect(
      container.read(analyticsReportProvider).requireValue.stats.totalPaise,
      0,
    );
    expect(
      container.read(dashboardSummaryProvider).requireValue.recent,
      isEmpty,
    );
    await controller.markZeroDay(now);
    expect(
      container.read(dashboardSummaryProvider).requireValue.today.status,
      DailySpendingStatus.confirmedZero,
    );
    expect(container.read(historyResultProvider).requireValue.zeroDays, 1);
    expect(
      container.read(analyticsReportProvider).requireValue.stats.knownDays,
      1,
    );
    expect(
      container
          .read(analyticsReportProvider)
          .requireValue
          .stats
          .averageDayPaise,
      0,
    );
    await controller.create(
      draft(1, now, ExpenseCategory.other, PaymentMethod.cash),
    );
    expect(container.read(historyResultProvider).requireValue.zeroDays, 0);
    expect(
      container.read(analyticsReportProvider).requireValue.stats.totalPaise,
      1,
    );
    container
        .read(analyticsQueryProvider.notifier)
        .select(SpendingPeriod.lastMonth, null);
    expect(
      container.read(analyticsReportProvider).requireValue.stats.expenses,
      isEmpty,
    );
  });
}
