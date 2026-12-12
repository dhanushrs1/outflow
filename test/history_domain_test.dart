import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/utils/date_period.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/history/domain/history_query.dart';
import 'package:outflow/features/history/domain/heatmap_calendar.dart';

void main() {
  final now = DateTime(2024, 3, 1);
  Expense expense(
    String id,
    DateTime date,
    int amount,
    ExpenseCategory category,
    PaymentMethod method,
    String note,
  ) => Expense(
    id: id,
    amountPaise: amount,
    category: category,
    paymentMethod: method,
    occurredAt: date,
    note: note,
  );
  final ledger = ExpenseLedger(
    expenses: [
      expense(
        'leap',
        DateTime(2024, 2, 29, 13),
        25000,
        ExpenseCategory.food,
        PaymentMethod.upi,
        'Lunch',
      ),
      expense(
        'march',
        now,
        50000,
        ExpenseCategory.travel,
        PaymentMethod.bankTransfer,
        'Train',
      ),
      expense(
        'old',
        DateTime(2023, 12, 31),
        100000,
        ExpenseCategory.food,
        PaymentMethod.cash,
        'Dinner',
      ),
    ],
    zeroDays: [DateTime(2024, 2, 28)],
  );
  test(
    'heatmap thresholds are exact and calendar handles leap/partial weeks',
    () {
      expect(
        [
          1,
          25000,
          25001,
          50000,
          50001,
          100000,
          100001,
        ].map(spendingThresholds.intensity),
        [1, 1, 2, 2, 3, 3, 4],
      );
      final leap = HeatmapCalendar(DateTime(2024, 2, 29));
      expect(leap.range.start, DateTime(2023, 3, 1));
      expect(leap.range.days, 366);
      expect(
        leap.weeks.every((week) => week.length == 7 && week.first.weekday == 1),
        isTrue,
      );
      final calendar = HeatmapCalendar(now);
      expect(
        calendar.weeks
            .expand((week) => week)
            .where((date) => date == DateTime(2024, 2, 29))
            .length,
        1,
      );
      expect(calendar.weeks.last.last.isAfter(now), isTrue);
    },
  );
  test(
    'history combines range, category, payment, bounds, and text search',
    () {
      final query = HistoryQuery(
        period: SpendingPeriod.allTime,
        search: 'lunch',
        filters: const ExpenseFilters(
          category: ExpenseCategory.food,
          payment: PaymentMethod.upi,
          minPaise: 1,
          maxPaise: 25000,
        ),
      );
      final result = HistoryResult(ledger, query, now);
      expect(result.expenses.single.id, 'leap');
      expect(result.totalPaise, 25000);
      expect(result.recordedDays, 1);
      expect(result.zeroDays, 1);
      expect(
        HistoryResult(
          ledger,
          query.withSearch('bank transfer').withFilters(const ExpenseFilters()),
          now,
        ).expenses.single.id,
        'march',
      );
      expect(
        HistoryResult(ledger, query.withSearch('missing'), now).expenses,
        isEmpty,
      );
      final month = HistoryResult(
        ledger,
        const HistoryQuery(period: SpendingPeriod.lastMonth),
        now,
      );
      expect(month.range.days, 29);
      expect(month.expenses.single.id, 'leap');
      expect(month.groups.keys.single, DateTime(2024, 2, 29));
      expect(
        HistoryResult(ledger, const HistoryQuery(), now).expenses.single.id,
        'march',
      );
    },
  );
  test(
    'week/year/all-time/custom range boundaries are inclusive and local',
    () {
      expect(
        periodRange(SpendingPeriod.thisWeek, now, ledger).start,
        DateTime(2024, 2, 26),
      );
      expect(
        periodRange(SpendingPeriod.thisYear, now, ledger).start,
        DateTime(2024),
      );
      expect(
        periodRange(SpendingPeriod.allTime, now, ledger).start,
        DateTime(2023, 12, 31),
      );
      final query = HistoryQuery(
        period: SpendingPeriod.custom,
        customRange: CalendarRange(
          DateTime(2024, 2, 28),
          DateTime(2024, 2, 29),
        ),
      );
      expect(HistoryResult(ledger, query, now).expenses.single.id, 'leap');
      expect(
        CalendarRange(DateTime(2024, 2, 28), DateTime(2024, 3, 1)).days,
        3,
      );
    },
  );
}
