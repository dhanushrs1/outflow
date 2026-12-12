import '../../expenses/domain/expense_ledger.dart';

class SpendingOverview {
  SpendingOverview(ExpenseLedger ledger)
    : count = ledger.expenses.length,
      totalPaise = ledger.expenses.fold(0, (total, e) => total + e.amountPaise),
      recordedDays = ledger.expenses
          .map((e) => calendarDate(e.occurredAt))
          .toSet()
          .length,
      zeroDays = ledger.zeroDays.length;
  final int count;
  final int totalPaise;
  final int recordedDays;
  final int zeroDays;
}
