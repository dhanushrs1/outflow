import '../../expenses/domain/expense.dart';
import '../../expenses/domain/expense_ledger.dart';

class DashboardSummary {
  DashboardSummary(ExpenseLedger ledger, DateTime now) {
    today = ledger.day(now, now);
    yesterday = ledger.day(shiftDate(today.date, -1), now);
    final monday = shiftDate(today.date, 1 - today.date.weekday);
    week = List.unmodifiable(
      List.generate(7, (index) => ledger.day(shiftDate(monday, index), now)),
    );
    weekTotalPaise = week.fold(0, (sum, day) => sum + day.totalPaise);
    final validExpenses = ledger.expenses.where(
      (expense) => !calendarDate(expense.occurredAt).isAfter(today.date),
    );
    monthTotalPaise = validExpenses
        .where(
          (expense) =>
              expense.occurredAt.year == today.date.year &&
              expense.occurredAt.month == today.date.month,
        )
        .fold(0, (sum, expense) => sum + expense.amountPaise);
    final sorted = validExpenses.toList()..sort(compareExpenses);
    recent = List.unmodifiable(sorted.take(5));
    hasExpenses = sorted.isNotEmpty;
  }
  late final DailySpending today;
  late final DailySpending yesterday;
  late final List<DailySpending> week;
  late final int weekTotalPaise;
  late final int monthTotalPaise;
  late final List<Expense> recent;
  late final bool hasExpenses;
  int? get differencePaise => today.isComparable && yesterday.isComparable
      ? today.totalPaise - yesterday.totalPaise
      : null;
}
