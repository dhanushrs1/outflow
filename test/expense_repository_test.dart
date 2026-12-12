import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/expenses/domain/amount_validation.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/home/presentation/dashboard_providers.dart';

void main() {
  final now = DateTime(2026, 12, 12, 18);
  ExpenseDraft draft({
    int amount = 12345,
    DateTime? date,
    ExpenseCategory category = ExpenseCategory.food,
    PaymentMethod payment = PaymentMethod.upi,
    String? note,
  }) => ExpenseDraft(
    amountPaise: amount,
    category: category,
    paymentMethod: payment,
    date: date ?? now,
    note: note,
  );
  test(
    'amount parser accepts exact paise and rejects invalid or oversized inputs',
    () {
      expect(parsePaise('250'), 25000);
      expect(parsePaise('0.01'), 1);
      expect(parsePaise(' 12.30 '), 1230);
      expect(parsePaise('9999999.99'), maxExpensePaise);
      for (final text in [
        '',
        '0',
        '-1',
        '1.001',
        '1e3',
        'NaN',
        '1,000',
        '10000000',
        '.5',
        '1.',
      ]) {
        expect(parsePaise(text), isNull, reason: text);
      }
      expect(amountInput(101), '1.01');
    },
  );
  test(
    'create, edit, move, and delete atomically maintain zero-day consistency',
    () async {
      final yesterday = shiftDate(now, -1);
      final repository = DemoExpenseRepository(
        ExpenseLedger(zeroDays: [now, yesterday]),
      );
      var ledger = await repository.create(draft(note: '  Lunch  '), now);
      final original = ledger.expenses.single;
      expect(original.note, 'Lunch');
      expect(ledger.zeroDays.contains(calendarDate(now)), isFalse);
      expect(original.createdAt, now.toUtc());
      ledger = await repository.update(
        original.id,
        draft(
          amount: 50000,
          date: yesterday,
          category: ExpenseCategory.travel,
          payment: PaymentMethod.bankTransfer,
        ),
        now.add(const Duration(minutes: 1)),
      );
      final updated = ledger.expenses.single;
      expect(updated.id, original.id);
      expect(updated.createdAt, original.createdAt);
      expect(updated.updatedAt.isAfter(original.updatedAt), isTrue);
      expect(ledger.zeroDays, isEmpty);
      expect(ledger.day(now, now).status, DailySpendingStatus.unrecorded);
      expect(ledger.day(yesterday, now).totalPaise, 50000);
      ledger = await repository.delete(original.id);
      expect(ledger.expenses, isEmpty);
      expect(ledger.day(yesterday, now).status, DailySpendingStatus.unrecorded);
      ledger = await repository.markZeroSpendingDay(yesterday, now);
      expect(
        ledger.day(yesterday, now).status,
        DailySpendingStatus.confirmedZero,
      );
      ledger = await repository.removeZeroSpendingDay(yesterday, now);
      expect(ledger.day(yesterday, now).status, DailySpendingStatus.unrecorded);
    },
  );
  test(
    'invalid writes leave ledger unchanged and identifiers remain unique',
    () async {
      final repository = DemoExpenseRepository(ExpenseLedger(zeroDays: [now]));
      await expectLater(
        repository.create(draft(date: shiftDate(now, 1)), now),
        throwsStateError,
      );
      expect((await repository.load()).zeroDays, {calendarDate(now)});
      await repository.create(draft(), now);
      final ledger = await repository.create(draft(), now);
      expect(ledger.expenses.map((expense) => expense.id).toSet().length, 2);
      await expectLater(
        repository.update('missing', draft(), now),
        throwsStateError,
      );
      await expectLater(repository.delete('missing'), throwsStateError);
      await expectLater(
        repository.markZeroSpendingDay(now, now),
        throwsStateError,
      );
      await expectLater(
        repository.removeZeroSpendingDay(shiftDate(now, 1), now),
        throwsStateError,
      );
    },
  );
  test(
    'all mutations update the same observable ledger and Home summary',
    () async {
      final container = ProviderContainer(
        overrides: [
          appNowProvider.overrideWithValue(now),
          expenseRepositoryProvider.overrideWithValue(
            DemoExpenseRepository(ExpenseLedger()),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(expenseLedgerProvider.future);
      final controller = container.read(expenseLedgerProvider.notifier);
      await controller.create(draft());
      expect(
        container.read(dashboardSummaryProvider).requireValue.today.totalPaise,
        12345,
      );
      final id = container
          .read(expenseLedgerProvider)
          .requireValue
          .expenses
          .single
          .id;
      await controller.updateExpense(id, draft(amount: 1));
      expect(
        container.read(dashboardSummaryProvider).requireValue.today.totalPaise,
        1,
      );
      await controller.delete(id);
      expect(
        container.read(dashboardSummaryProvider).requireValue.today.status,
        DailySpendingStatus.unrecorded,
      );
      await controller.markZeroDay(now);
      expect(
        container.read(dashboardSummaryProvider).requireValue.today.status,
        DailySpendingStatus.confirmedZero,
      );
    },
  );
}
