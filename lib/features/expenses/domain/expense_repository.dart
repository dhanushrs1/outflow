import 'expense.dart';
import 'expense_ledger.dart';

abstract interface class ExpenseRepository {
  Future<ExpenseLedger> load();
  Future<ExpenseLedger> clearAll();
  Future<ExpenseLedger> create(ExpenseDraft draft, DateTime now);
  Future<ExpenseLedger> update(String id, ExpenseDraft draft, DateTime now);
  Future<ExpenseLedger> delete(String id);
  Future<ExpenseLedger> markZeroSpendingDay(DateTime date, DateTime now);
  Future<ExpenseLedger> removeZeroSpendingDay(DateTime date, DateTime now);
}
