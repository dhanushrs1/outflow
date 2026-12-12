import '../domain/expense.dart';
import '../domain/expense_ledger.dart';
import '../domain/expense_repository.dart';

/// Temporary demo data, held only in memory. Never represents an authenticated user.
class DemoExpenseRepository implements ExpenseRepository {
  DemoExpenseRepository(ExpenseLedger initial) : _ledger = initial;
  factory DemoExpenseRepository.seeded(DateTime now) {
    final today = calendarDate(now);
    final expenses = <Expense>[];
    void add(
      int offset,
      int hour,
      int amount,
      ExpenseCategory category,
      PaymentMethod method,
    ) {
      final day = shiftDate(today, -offset);
      expenses.add(
        Expense(
          id: 'demo-${expenses.length}',
          amountPaise: amount,
          category: category,
          paymentMethod: method,
          occurredAt: DateTime(day.year, day.month, day.day, hour, 15),
        ),
      );
    }

    add(0, 8, 25000, ExpenseCategory.food, PaymentMethod.upi);
    add(0, 10, 12000, ExpenseCategory.transport, PaymentMethod.cash);
    add(0, 13, 35000, ExpenseCategory.shopping, PaymentMethod.debitCard);
    add(0, 16, 13000, ExpenseCategory.entertainment, PaymentMethod.upi);
    add(1, 12, 65000, ExpenseCategory.groceries, PaymentMethod.creditCard);
    add(3, 9, 149900, ExpenseCategory.bills, PaymentMethod.upi);
    add(5, 14, 42000, ExpenseCategory.health, PaymentMethod.debitCard);
    add(8, 11, 89900, ExpenseCategory.education, PaymentMethod.creditCard);
    add(12, 15, 18000, ExpenseCategory.other, PaymentMethod.other);
    return DemoExpenseRepository(
      ExpenseLedger(
        expenses: expenses,
        zeroDays: [shiftDate(today, -2), shiftDate(today, -6)],
      ),
    );
  }

  ExpenseLedger _ledger;
  int _sequence = 0;

  Expense _record(ExpenseDraft draft, DateTime now, {Expense? original}) {
    if (draft.date.isAfter(calendarDate(now))) {
      throw StateError('Expense dates cannot be in the future.');
    }
    final date = DateTime(
      draft.date.year,
      draft.date.month,
      draft.date.day,
      now.hour,
      now.minute,
      now.second,
      now.millisecond,
      now.microsecond,
    );
    return Expense(
      id: original?.id ?? 'manual-${now.microsecondsSinceEpoch}-${_sequence++}',
      amountPaise: draft.amountPaise,
      category: draft.category,
      paymentMethod: draft.paymentMethod,
      occurredAt: date,
      note: draft.note,
      createdAt: original?.createdAt ?? now,
      updatedAt: now,
      userId: original?.userId,
    );
  }

  @override
  Future<ExpenseLedger> create(ExpenseDraft draft, DateTime now) async {
    final expense = _record(draft, now);
    _ledger = ExpenseLedger(
      expenses: [..._ledger.expenses, expense],
      zeroDays: _ledger.zeroDays.where(
        (day) => day != calendarDate(expense.occurredAt),
      ),
    );
    return _ledger;
  }

  @override
  Future<ExpenseLedger> update(
    String id,
    ExpenseDraft draft,
    DateTime now,
  ) async {
    final original = _ledger.expenses
        .where((expense) => expense.id == id)
        .firstOrNull;
    if (original == null) throw StateError('Expense no longer exists.');
    final updated = _record(draft, now, original: original);
    _ledger = ExpenseLedger(
      expenses: _ledger.expenses.map(
        (expense) => expense.id == id ? updated : expense,
      ),
      zeroDays: _ledger.zeroDays.where(
        (day) => day != calendarDate(updated.occurredAt),
      ),
    );
    return _ledger;
  }

  @override
  Future<ExpenseLedger> delete(String id) async {
    if (!_ledger.expenses.any((expense) => expense.id == id)) {
      throw StateError('Expense no longer exists.');
    }
    _ledger = ExpenseLedger(
      expenses: _ledger.expenses.where((expense) => expense.id != id),
      zeroDays: _ledger.zeroDays,
    );
    return _ledger;
  }

  @override
  Future<ExpenseLedger> removeZeroSpendingDay(
    DateTime date,
    DateTime now,
  ) async {
    if (calendarDate(date).isAfter(calendarDate(now))) {
      throw StateError('Future days cannot be changed.');
    }
    _ledger = ExpenseLedger(
      expenses: _ledger.expenses,
      zeroDays: _ledger.zeroDays.where((day) => day != calendarDate(date)),
    );
    return _ledger;
  }

  @override
  Future<ExpenseLedger> load() async => _ledger;
  @override
  Future<ExpenseLedger> clearAll() async => _ledger = ExpenseLedger();
  @override
  Future<ExpenseLedger> markZeroSpendingDay(DateTime date, DateTime now) async {
    _ledger = _ledger.confirmZeroDay(date, now);
    return _ledger;
  }
}
