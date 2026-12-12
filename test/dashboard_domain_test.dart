import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/utils/formatters.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/home/domain/dashboard_summary.dart';

Expense record(String id, DateTime date, int paise) => Expense(
  id: id,
  amountPaise: paise,
  category: ExpenseCategory.food,
  paymentMethod: PaymentMethod.upi,
  occurredAt: date,
);

void main() {
  final now = DateTime(2026, 12, 12, 18);
  test('integer rupee formatting uses Indian grouping and exact paise', () {
    expect(formatRupees(0), '₹0.00');
    expect(formatRupees(1), '₹0.01');
    expect(formatRupees(99999), '₹999.99');
    expect(formatRupees(123456789), '₹12,34,567.89');
    expect(formatRupees(-125), '−₹1.25');
    expect(formatRupees(10000000), '₹1,00,000.00');
  });

  test(
    'daily totals/count combine local calendar dates, not exact timestamps',
    () {
      final ledger = ExpenseLedger(
        expenses: [
          record('a', DateTime(2026, 12, 12, 0, 1), 101),
          record('b', DateTime(2026, 12, 12, 23, 59), 202),
          record('c', DateTime(2026, 12, 11, 23, 59), 400),
        ],
      );
      expect(ledger.day(now, now).totalPaise, 303);
      expect(ledger.day(now, now).count, 2);
      expect(ledger.day(now, now).status, DailySpendingStatus.recorded);
      final utcInstant = DateTime(2026, 12, 12, 1).toUtc();
      expect(calendarDate(utcInstant), DateTime(2026, 12, 12));
      expect(calendarDate(utcInstant), calendarDate(utcInstant.toLocal()));
    },
  );

  test('Monday week and calendar month totals cross month/year correctly', () {
    final reference = DateTime(2027, 1, 3, 10);
    final ledger = ExpenseLedger(
      expenses: [
        record('sunday-before', DateTime(2026, 12, 27), 100),
        record('monday', DateTime(2026, 12, 28), 200),
        record('dec-end', DateTime(2026, 12, 31), 300),
        record('jan-start', DateTime(2027, 1, 1), 400),
        record('today', reference, 500),
        record('future', DateTime(2027, 1, 4), 99999),
        record('old-year', DateTime(2026, 1, 1), 99999),
      ],
    );
    final summary = DashboardSummary(ledger, reference);
    expect(summary.week.map((day) => day.date.weekday), [1, 2, 3, 4, 5, 6, 7]);
    expect(summary.week.first.date, DateTime(2026, 12, 28));
    expect(summary.weekTotalPaise, 1400);
    expect(summary.monthTotalPaise, 900);
    expect(summary.recent.first.id, 'today');
    expect(summary.recent.length, 5);
    expect(summary.recent.any((expense) => expense.id == 'future'), isFalse);
  });

  test('unrecorded, confirmed zero, recorded, and future remain distinct', () {
    final ledger = ExpenseLedger(
      expenses: [record('a', now, 100)],
      zeroDays: [DateTime(2026, 12, 10)],
    );
    expect(ledger.day(now, now).status, DailySpendingStatus.recorded);
    expect(
      ledger.day(DateTime(2026, 12, 10), now).status,
      DailySpendingStatus.confirmedZero,
    );
    expect(
      ledger.day(DateTime(2026, 12, 11), now).status,
      DailySpendingStatus.unrecorded,
    );
    expect(
      ledger.day(DateTime(2026, 12, 13), now).status,
      DailySpendingStatus.future,
    );
    expect(DashboardSummary(ledger, now).differencePaise, isNull);
    expect(() => ledger.expenses.clear(), throwsUnsupportedError);
    expect(() => ledger.zeroDays.clear(), throwsUnsupportedError);
  });

  test(
    'zero confirmation only permits expense-free today and is idempotent',
    () async {
      final repository = DemoExpenseRepository(ExpenseLedger());
      final result = await repository.markZeroSpendingDay(now, now);
      expect(result.day(now, now).status, DailySpendingStatus.confirmedZero);
      expect((await repository.load()).zeroDays, {calendarDate(now)});
      await repository.markZeroSpendingDay(now, now);
      expect((await repository.load()).zeroDays.length, 1);
      expect(result.confirmZeroDay(shiftDate(now, -1), now).zeroDays.length, 2);
      expect(
        () => result.confirmZeroDay(shiftDate(now, 1), now),
        throwsStateError,
      );
      final expenses = ExpenseLedger(expenses: [record('a', now, 1)]);
      expect(() => expenses.confirmZeroDay(now, now), throwsStateError);
      expect(
        () => ExpenseLedger(expenses: expenses.expenses, zeroDays: [now]),
        throwsArgumentError,
      );
      expect(() => record('invalid', now, 0), throwsArgumentError);
    },
  );

  test('zero confirmation rechecks date after a midnight rollover', () async {
    final repository = DemoExpenseRepository(ExpenseLedger());
    await expectLater(
      repository.markZeroSpendingDay(shiftDate(now, 1), now),
      throwsStateError,
    );
    expect((await repository.load()).zeroDays, isEmpty);
  });

  test('comparisons require confirmed days and never divide by zero', () {
    final ledger = ExpenseLedger(
      expenses: [record('a', now, 85000)],
      zeroDays: [shiftDate(calendarDate(now), -1)],
    );
    expect(DashboardSummary(ledger, now).differencePaise, 85000);
    final empty = DashboardSummary(ExpenseLedger(), now);
    expect(empty.hasExpenses, isFalse);
    expect(empty.today.totalPaise, 0);
    expect(empty.weekTotalPaise, 0);
    expect(empty.monthTotalPaise, 0);
    expect(empty.recent, isEmpty);
    expect(empty.differencePaise, isNull);
  });

  test(
    'demo seed, recent rows, chart, and summaries share one ledger',
    () async {
      final ledger = await DemoExpenseRepository.seeded(now).load();
      final summary = DashboardSummary(ledger, now);
      expect(summary.today.totalPaise, 85000);
      expect(summary.today.count, 4);
      expect(
        summary.weekTotalPaise,
        summary.week.fold<int>(0, (sum, day) => sum + day.totalPaise),
      );
      expect(
        summary.recent
            .take(4)
            .fold<int>(0, (sum, expense) => sum + expense.amountPaise),
        summary.today.totalPaise,
      );
      expect(
        ledger.day(shiftDate(now, -2), now).status,
        DailySpendingStatus.confirmedZero,
      );
      expect(
        ledger.day(shiftDate(now, -4), now).status,
        DailySpendingStatus.unrecorded,
      );
      expect(summary.week.last.status, DailySpendingStatus.future);
    },
  );

  test('clock rollover changes daily/week/month windows without regenerating records', () {
    final ledger = ExpenseLedger(
      expenses: [record('a', DateTime(2027, 1, 31, 23, 59), 500)],
    );
    final next = DashboardSummary(ledger, DateTime(2027, 2, 1));
    expect(next.today.status, DailySpendingStatus.unrecorded);
    expect(next.monthTotalPaise, 0);
    expect(next.weekTotalPaise, 0);
    expect(next.recent.single.amountPaise, 500);
  });
}
