import '../../../core/utils/date_period.dart';
import '../../expenses/domain/expense.dart';
import '../../expenses/domain/expense_ledger.dart';

int roundedRatio(int numerator, int denominator) =>
    denominator == 0 ? 0 : (numerator + denominator ~/ 2) ~/ denominator;
int basisPoints(int part, int whole) => roundedRatio(part * 10000, whole);
String formatPercent(int points) =>
    '${points < 0 ? '−' : ''}${points.abs() ~/ 100}.${(points.abs() % 100) ~/ 10}%';

class SpendingStats {
  SpendingStats(ExpenseLedger ledger, this.range) {
    expenses = List.unmodifiable(
      ledger.expenses
          .where((expense) => range.contains(expense.occurredAt))
          .toList()
        ..sort(compareExpenses),
    );
    final totals = <DateTime, int>{};
    for (final expense in expenses) {
      final day = calendarDate(expense.occurredAt);
      totals.update(
        day,
        (value) => value + expense.amountPaise,
        ifAbsent: () => expense.amountPaise,
      );
    }
    dayTotals = Map.unmodifiable(totals);
    zeroDates = Set.unmodifiable(ledger.zeroDays.where(range.contains));
    totalPaise = expenses.fold(0, (sum, expense) => sum + expense.amountPaise);
  }
  final CalendarRange range;
  late final List<Expense> expenses;
  late final Map<DateTime, int> dayTotals;
  late final Set<DateTime> zeroDates;
  late final int totalPaise;
  int get knownDays => dayTotals.length + zeroDates.length;
  int get unrecordedDays => range.days - knownDays;
  int get coverageBasisPoints => basisPoints(knownDays, range.days);
  int? get averageDayPaise =>
      knownDays == 0 ? null : roundedRatio(totalPaise, knownDays);
  int? get averageTransactionPaise =>
      expenses.isEmpty ? null : roundedRatio(totalPaise, expenses.length);
}

class SpendingBreakdown<T> {
  const SpendingBreakdown({
    required this.key,
    required this.totalPaise,
    required this.count,
    required this.percentageBasisPoints,
  });
  final T key;
  final int totalPaise;
  final int count;
  final int percentageBasisPoints;
}

enum TrendAggregation { daily, weekly, monthly }

class TrendBucket {
  const TrendBucket({
    required this.range,
    required this.totalPaise,
    required this.knownDays,
  });
  final CalendarRange range;
  final int? totalPaise;
  final int knownDays;
  bool get partial => knownDays > 0 && knownDays < range.days;
}

class PeriodComparison {
  const PeriodComparison({required this.current, required this.previous});
  final SpendingStats current;
  final SpendingStats previous;
  int get differencePaise => current.totalPaise - previous.totalPaise;
  int? get differenceBasisPoints => previous.totalPaise == 0
      ? null
      : basisPoints(differencePaise.abs(), previous.totalPaise) *
            (differencePaise < 0 ? -1 : 1);
  bool get incompleteCoverage =>
      current.unrecordedDays > 0 || previous.unrecordedDays > 0;
}

class AnalyticsReport {
  AnalyticsReport(
    ExpenseLedger ledger,
    SpendingPeriod period,
    DateTime now, {
    CalendarRange? custom,
  }) {
    stats = SpendingStats(
      ledger,
      periodRange(period, now, ledger, custom: custom),
    );
    categories = _breakdown(
      stats.expenses,
      (expense) => expense.category,
      stats.totalPaise,
      ExpenseCategory.values,
    );
    payments = _breakdown(
      stats.expenses,
      (expense) => expense.paymentMethod,
      stats.totalPaise,
      PaymentMethod.values,
    );
    aggregation = stats.range.days <= 31
        ? TrendAggregation.daily
        : stats.range.days <= 120
        ? TrendAggregation.weekly
        : TrendAggregation.monthly;
    final buckets = <TrendBucket>[];
    for (var start = stats.range.start; !start.isAfter(stats.range.end);) {
      final proposedEnd = switch (aggregation) {
        TrendAggregation.daily => start,
        TrendAggregation.weekly => shiftDate(start, 7 - start.weekday),
        TrendAggregation.monthly => DateTime(start.year, start.month + 1, 0),
      };
      final end = proposedEnd.isAfter(stats.range.end)
          ? stats.range.end
          : proposedEnd;
      final range = CalendarRange(start, end);
      final recorded = stats.dayTotals.entries.where(
        (entry) => range.contains(entry.key),
      );
      final known =
          recorded.length + stats.zeroDates.where(range.contains).length;
      buckets.add(
        TrendBucket(
          range: range,
          totalPaise: known == 0
              ? null
              : recorded.fold<int>(0, (sum, entry) => sum + entry.value),
          knownDays: known,
        ),
      );
      start = shiftDate(end, 1);
    }
    trend = List.unmodifiable(buckets);
    final sortedDays = stats.dayTotals.entries.toList()
      ..sort((a, b) {
        final amount = b.value.compareTo(a.value);
        return amount != 0 ? amount : b.key.compareTo(a.key);
      });
    highestDay = sortedDays.firstOrNull;
    final sortedExpenses = stats.expenses.toList()
      ..sort((a, b) {
        final amount = b.amountPaise.compareTo(a.amountPaise);
        return amount != 0 ? amount : compareExpenses(a, b);
      });
    largestExpense = sortedExpenses.firstOrNull;
    final frequent = payments.toList()
      ..sort((a, b) {
        final count = b.count.compareTo(a.count);
        return count != 0
            ? count
            : PaymentMethod.values
                  .indexOf(a.key)
                  .compareTo(PaymentMethod.values.indexOf(b.key));
      });
    frequentPayment = frequent.firstOrNull;
    final previous = SpendingStats(ledger, previousPeriod(period, stats.range));
    final isPartialMonth =
        period == SpendingPeriod.thisMonth &&
        stats.range.end.day <
            DateTime(stats.range.end.year, stats.range.end.month + 1, 0).day;
    final currentComparison =
        isPartialMonth && previous.range.days < stats.range.days
        ? SpendingStats(
            ledger,
            CalendarRange(
              stats.range.start,
              shiftDate(stats.range.start, previous.range.days - 1),
            ),
          )
        : stats;
    comparison =
        period == SpendingPeriod.allTime ||
            currentComparison.knownDays == 0 ||
            previous.knownDays == 0
        ? null
        : PeriodComparison(current: currentComparison, previous: previous);
  }
  late final SpendingStats stats;
  late final List<SpendingBreakdown<ExpenseCategory>> categories;
  late final List<SpendingBreakdown<PaymentMethod>> payments;
  late final TrendAggregation aggregation;
  late final List<TrendBucket> trend;
  late final MapEntry<DateTime, int>? highestDay;
  late final Expense? largestExpense;
  late final SpendingBreakdown<PaymentMethod>? frequentPayment;
  late final PeriodComparison? comparison;
}

List<SpendingBreakdown<T>> _breakdown<T>(
  List<Expense> expenses,
  T Function(Expense) keyOf,
  int total,
  List<T> order,
) {
  final groups = <T, List<Expense>>{};
  for (final expense in expenses) {
    groups.putIfAbsent(keyOf(expense), () => []).add(expense);
  }
  final result =
      groups.entries.map((entry) {
        final amount = entry.value.fold<int>(
          0,
          (sum, expense) => sum + expense.amountPaise,
        );
        return SpendingBreakdown(
          key: entry.key,
          totalPaise: amount,
          count: entry.value.length,
          percentageBasisPoints: basisPoints(amount, total),
        );
      }).toList()..sort((a, b) {
        final amount = b.totalPaise.compareTo(a.totalPaise);
        return amount != 0
            ? amount
            : order.indexOf(a.key).compareTo(order.indexOf(b.key));
      });
  return List.unmodifiable(result);
}
