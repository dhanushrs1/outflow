import 'expense.dart';

DateTime calendarDate(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

DateTime shiftDate(DateTime value, int days) {
  final local = calendarDate(value);
  return DateTime(local.year, local.month, local.day + days);
}

enum DailySpendingStatus { recorded, confirmedZero, unrecorded, future }

class DailySpending {
  const DailySpending({
    required this.date,
    required this.status,
    required this.totalPaise,
    required this.count,
  });
  final DateTime date;
  final DailySpendingStatus status;
  final int totalPaise;
  final int count;
  bool get isComparable =>
      status == DailySpendingStatus.recorded ||
      status == DailySpendingStatus.confirmedZero;
  String get statusLabel => switch (status) {
    DailySpendingStatus.recorded => 'Recorded spending',
    DailySpendingStatus.confirmedZero => 'Confirmed zero spending',
    DailySpendingStatus.unrecorded => 'Unrecorded',
    DailySpendingStatus.future => 'Future date',
  };
}

class ExpenseLedger {
  ExpenseLedger({
    Iterable<Expense> expenses = const [],
    Iterable<DateTime> zeroDays = const [],
  }) : expenses = List.unmodifiable(expenses),
       zeroDays = Set.unmodifiable(zeroDays.map(calendarDate)) {
    for (final expense in this.expenses) {
      final date = calendarDate(expense.occurredAt);
      _totals[date] = (_totals[date] ?? 0) + expense.amountPaise;
      _counts[date] = (_counts[date] ?? 0) + 1;
    }
    if (this.expenses.any(
      (expense) => this.zeroDays.contains(calendarDate(expense.occurredAt)),
    )) {
      throw ArgumentError('An expense day cannot also be a zero-spending day.');
    }
  }
  final Map<DateTime, int> _totals = {};
  final Map<DateTime, int> _counts = {};
  final List<Expense> expenses;
  final Set<DateTime> zeroDays;

  DailySpending day(DateTime value, DateTime now) {
    final date = calendarDate(value);
    final today = calendarDate(now);
    final count = _counts[date] ?? 0;
    final future = date.isAfter(today);
    return DailySpending(
      date: date,
      status: future
          ? DailySpendingStatus.future
          : count > 0
          ? DailySpendingStatus.recorded
          : zeroDays.contains(date)
          ? DailySpendingStatus.confirmedZero
          : DailySpendingStatus.unrecorded,
      totalPaise: future ? 0 : (_totals[date] ?? 0),
      count: future ? 0 : count,
    );
  }

  ExpenseLedger confirmZeroDay(DateTime value, DateTime now) {
    final today = calendarDate(now);
    final date = calendarDate(value);
    if (date.isAfter(today)) {
      throw StateError('Future days cannot be marked as zero spending.');
    }
    if (day(date, now).count != 0) {
      throw StateError(
        'This day already has expenses. It cannot be marked as zero spending.',
      );
    }
    return ExpenseLedger(expenses: expenses, zeroDays: {...zeroDays, date});
  }
}
