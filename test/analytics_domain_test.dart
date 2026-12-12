import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/utils/date_period.dart';
import 'package:outflow/features/analytics/domain/analytics_report.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';

void main() {
  test('partial short-month comparison uses equal elapsed durations', () {
    final ledger = ExpenseLedger(
      expenses: [
        Expense(
          id: 'previous',
          amountPaise: 100,
          category: ExpenseCategory.other,
          paymentMethod: PaymentMethod.cash,
          occurredAt: DateTime(2025, 2, 1),
        ),
        Expense(
          id: 'current',
          amountPaise: 200,
          category: ExpenseCategory.other,
          paymentMethod: PaymentMethod.cash,
          occurredAt: DateTime(2025, 3, 1),
        ),
        Expense(
          id: 'extra',
          amountPaise: 300,
          category: ExpenseCategory.other,
          paymentMethod: PaymentMethod.cash,
          occurredAt: DateTime(2025, 3, 29),
        ),
      ],
    );
    final report = AnalyticsReport(
      ledger,
      SpendingPeriod.thisMonth,
      DateTime(2025, 3, 30),
    );
    expect(report.stats.totalPaise, 500);
    expect(report.comparison!.current.range.days, 28);
    expect(report.comparison!.previous.range.days, 28);
    expect(report.comparison!.current.totalPaise, 200);
  });
  final now = DateTime(2024, 3, 3);
  Expense record(
    String id,
    int day,
    int amount,
    ExpenseCategory category,
    PaymentMethod payment,
  ) => Expense(
    id: id,
    amountPaise: amount,
    category: category,
    paymentMethod: payment,
    occurredAt: DateTime(2024, 3, day),
  );
  final ledger = ExpenseLedger(
    expenses: [
      record('a', 1, 10001, ExpenseCategory.food, PaymentMethod.upi),
      record('b', 1, 20000, ExpenseCategory.food, PaymentMethod.cash),
      record('c', 3, 9999, ExpenseCategory.travel, PaymentMethod.upi),
    ],
    zeroDays: [DateTime(2024, 3, 2)],
  );
  test('averages use integer paise, known days, and unique daily counts', () {
    final report = AnalyticsReport(ledger, SpendingPeriod.thisMonth, now);
    expect(report.stats.totalPaise, 40000);
    expect(report.stats.dayTotals.length, 2);
    expect(report.stats.zeroDates.length, 1);
    expect(report.stats.knownDays, 3);
    expect(report.stats.unrecordedDays, 0);
    expect(report.stats.coverageBasisPoints, 10000);
    expect(report.stats.averageDayPaise, 13333);
    expect(report.stats.averageTransactionPaise, 13333);
    expect(report.highestDay!.key, DateTime(2024, 3, 1));
    expect(report.highestDay!.value, 30001);
    expect(report.largestExpense!.id, 'b');
    expect(report.frequentPayment!.key, PaymentMethod.upi);
  });
  test(
    'category/payment distributions derive amounts, counts and percentages',
    () {
      final report = AnalyticsReport(ledger, SpendingPeriod.thisMonth, now);
      expect(report.categories.first.key, ExpenseCategory.food);
      expect(report.categories.first.totalPaise, 30001);
      expect(report.categories.first.percentageBasisPoints, 7500);
      expect(report.categories.length, 2);
      expect(report.payments.first.totalPaise, 20000);
      expect(
        report.payments.fold<int>(0, (sum, entry) => sum + entry.count),
        3,
      );
      expect(
        report.categories.fold<int>(0, (sum, entry) => sum + entry.totalPaise),
        report.stats.totalPaise,
      );
      expect(formatPercent(7500), '75.0%');
    },
  );
  test('empty, zero-only and unrecorded periods avoid fabricated averages and gaps', () {
    final empty = AnalyticsReport(
      ExpenseLedger(),
      SpendingPeriod.thisMonth,
      now,
    );
    expect(empty.stats.averageDayPaise, isNull);
    expect(empty.stats.averageTransactionPaise, isNull);
    expect(empty.stats.unrecordedDays, 3);
    expect(empty.stats.coverageBasisPoints, 0);
    expect(empty.categories, isEmpty);
    expect(empty.payments, isEmpty);
    expect(empty.comparison, isNull);
    expect(empty.highestDay, isNull);
    expect(empty.trend.every((bucket) => bucket.totalPaise == null), isTrue);
    final zero = AnalyticsReport(
      ExpenseLedger(zeroDays: [DateTime(2024, 3, 2)]),
      SpendingPeriod.thisMonth,
      now,
    );
    expect(zero.stats.averageDayPaise, 0);
    expect(zero.stats.averageTransactionPaise, isNull);
    expect(zero.stats.knownDays, 1);
    expect(zero.stats.unrecordedDays, 2);
    expect(zero.trend[1].totalPaise, 0);
    expect(zero.trend[0].totalPaise, isNull);
    expect(zero.stats.coverageBasisPoints, 3333);
  });
  test('daily, weekly and monthly trends preserve missing data and partial coverage', () {
    final daily = AnalyticsReport(ledger, SpendingPeriod.thisMonth, now);
    expect(daily.aggregation, TrendAggregation.daily);
    expect(daily.trend.length, 3);
    expect(daily.trend[1].totalPaise, 0);
    final weekly = AnalyticsReport(ledger, SpendingPeriod.last3Months, now);
    expect(weekly.aggregation, TrendAggregation.weekly);
    expect(weekly.trend.last.partial, isTrue);
    expect(weekly.trend.first.totalPaise, isNull);
    expect(
      weekly.trend
          .where((bucket) => bucket.totalPaise != null)
          .fold<int>(0, (sum, bucket) => sum + bucket.totalPaise!),
      40000,
    );
    final monthly = AnalyticsReport(
      ledger,
      SpendingPeriod.thisYear,
      DateTime(2024, 12, 31),
    );
    expect(monthly.aggregation, TrendAggregation.monthly);
    expect(monthly.trend[2].totalPaise, 40000);
    expect(monthly.trend[3].totalPaise, isNull);
  });
  test('current periods compare equivalent elapsed dates across leap/year boundaries', () {
    final month = CalendarRange(DateTime(2024, 3, 1), DateTime(2024, 3, 3));
    final previous = previousPeriod(SpendingPeriod.thisMonth, month);
    expect(previous.start, DateTime(2024, 2, 1));
    expect(previous.end, DateTime(2024, 2, 3));
    final week = previousPeriod(
      SpendingPeriod.thisWeek,
      CalendarRange(DateTime(2024, 1, 1), DateTime(2024, 1, 3)),
    );
    expect(week.start, DateTime(2023, 12, 25));
    expect(week.days, 3);
    final year = previousPeriod(
      SpendingPeriod.thisYear,
      CalendarRange(DateTime(2024), DateTime(2024, 3, 1)),
    );
    expect(year.days, 61);
    expect(year.end, DateTime(2023, 3, 2));
    final both = ExpenseLedger(
      expenses: [
        ...ledger.expenses,
        Expense(
          id: 'prev',
          amountPaise: 20000,
          category: ExpenseCategory.food,
          paymentMethod: PaymentMethod.upi,
          occurredAt: DateTime(2024, 2, 1),
        ),
      ],
    );
    final comparison = AnalyticsReport(
      both,
      SpendingPeriod.thisMonth,
      now,
    ).comparison!;
    expect(comparison.differencePaise, 20000);
    expect(comparison.differenceBasisPoints, 10000);
    expect(comparison.incompleteCoverage, isTrue);
    final previousZero = ExpenseLedger(
      expenses: ledger.expenses,
      zeroDays: [DateTime(2024, 2, 1)],
    );
    expect(
      AnalyticsReport(
        previousZero,
        SpendingPeriod.thisMonth,
        now,
      ).comparison!.differenceBasisPoints,
      isNull,
    );
  });
  test('future days and multiple same-day expenses do not inflate recording coverage', () {
    final report = AnalyticsReport(
      ExpenseLedger(
        expenses: [
          ...ledger.expenses,
          record(
            'future',
            4,
            999999,
            ExpenseCategory.other,
            PaymentMethod.other,
          ),
        ],
      ),
      SpendingPeriod.thisMonth,
      now,
    );
    expect(report.stats.totalPaise, 40000);
    expect(report.stats.knownDays, 2);
    expect(report.stats.unrecordedDays, 1);
    expect(report.stats.coverageBasisPoints, 6667);
  });
}
