import '../../features/expenses/domain/expense_ledger.dart';

enum SpendingPeriod {
  thisWeek('This week'),
  thisMonth('This month'),
  lastMonth('Last month'),
  last3Months('Last 3 months'),
  last6Months('Last 6 months'),
  thisYear('This year'),
  allTime('All time'),
  custom('Custom date range');

  const SpendingPeriod(this.label);
  final String label;
}

class CalendarRange {
  CalendarRange(DateTime start, DateTime end)
    : start = calendarDate(start),
      end = calendarDate(end) {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError('Range end precedes start.');
    }
  }
  final DateTime start;
  final DateTime end;
  bool contains(DateTime date) {
    final day = calendarDate(date);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  int get days =>
      DateTime.utc(
        end.year,
        end.month,
        end.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;
  Iterable<DateTime> get dates sync* {
    for (var day = start; !day.isAfter(end); day = shiftDate(day, 1)) {
      yield day;
    }
  }
}

CalendarRange periodRange(
  SpendingPeriod period,
  DateTime now,
  ExpenseLedger ledger, {
  CalendarRange? custom,
}) {
  final today = calendarDate(now);
  final month = DateTime(today.year, today.month);
  return switch (period) {
    SpendingPeriod.thisWeek => CalendarRange(
      shiftDate(today, 1 - today.weekday),
      today,
    ),
    SpendingPeriod.thisMonth => CalendarRange(month, today),
    SpendingPeriod.lastMonth => CalendarRange(
      DateTime(today.year, today.month - 1),
      shiftDate(month, -1),
    ),
    SpendingPeriod.last3Months => CalendarRange(
      DateTime(today.year, today.month - 2),
      today,
    ),
    SpendingPeriod.last6Months => CalendarRange(
      DateTime(today.year, today.month - 5),
      today,
    ),
    SpendingPeriod.thisYear => CalendarRange(DateTime(today.year), today),
    SpendingPeriod.allTime => CalendarRange(_firstDate(ledger, today), today),
    SpendingPeriod.custom => CalendarRange(
      custom?.start.isAfter(today) == true ? today : custom?.start ?? today,
      custom?.end.isBefore(today) == true ? custom!.end : today,
    ),
  };
}

DateTime _firstDate(ExpenseLedger ledger, DateTime today) {
  var first = today;
  for (final date in [
    ...ledger.expenses.map((expense) => calendarDate(expense.occurredAt)),
    ...ledger.zeroDays,
  ]) {
    if (date.isBefore(first)) first = date;
  }
  return first;
}

CalendarRange previousPeriod(SpendingPeriod period, CalendarRange current) {
  final start = current.start;
  if (period == SpendingPeriod.thisWeek) {
    return CalendarRange(shiftDate(start, -7), shiftDate(current.end, -7));
  }
  if (period == SpendingPeriod.thisMonth ||
      period == SpendingPeriod.lastMonth) {
    final previousStart = DateTime(start.year, start.month - 1);
    final previousEnd = shiftDate(start, -1);
    return CalendarRange(
      previousStart,
      period == SpendingPeriod.lastMonth
          ? previousEnd
          : (shiftDate(previousStart, current.days - 1).isAfter(previousEnd)
                ? previousEnd
                : shiftDate(previousStart, current.days - 1)),
    );
  }
  if (period == SpendingPeriod.thisYear) {
    final previousStart = DateTime(start.year - 1);
    final previousEnd = DateTime(start.year - 1, 12, 31);
    final elapsed = shiftDate(previousStart, current.days - 1);
    return CalendarRange(
      previousStart,
      elapsed.isAfter(previousEnd) ? previousEnd : elapsed,
    );
  }
  if (period == SpendingPeriod.last3Months ||
      period == SpendingPeriod.last6Months) {
    final months = period == SpendingPeriod.last3Months ? 3 : 6;
    final previousStart = DateTime(start.year, start.month - months);
    final previousEnd = shiftDate(start, -1);
    final elapsedEnd = shiftDate(previousStart, current.days - 1);
    return CalendarRange(
      previousStart,
      elapsedEnd.isAfter(previousEnd) ? previousEnd : elapsedEnd,
    );
  }
  return CalendarRange(shiftDate(start, -current.days), shiftDate(start, -1));
}
