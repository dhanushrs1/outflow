import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'package:outflow/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/expenses/presentation/widgets/expense_transaction_row.dart';

void main() {
  testWidgets(
    'details edit reuses form, preserves identity, and delete refreshes screens',
    (tester) async {
      final now = DateTime(2026, 12, 12, 18);
      final repository = DemoExpenseRepository(ExpenseLedger());
      await repository.create(
        ExpenseDraft(
          amountPaise: 25000,
          category: ExpenseCategory.food,
          paymentMethod: PaymentMethod.upi,
          date: now,
          note: 'Lunch',
        ),
        now,
      );
      final original = (await repository.load()).expenses.single;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            appNowProvider.overrideWithValue(now),
            expenseRepositoryProvider.overrideWithValue(repository),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      final row = find.byType(ExpenseTransactionRow);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Expense details'), findsOneWidget);
      await tester.ensureVisible(find.text('Edit expense'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit expense'));
      await tester.pumpAndSettle();
      final amount = find.byKey(const ValueKey('expense-amount'));
      expect(tester.widget<TextFormField>(amount).controller!.text, '250.00');
      await tester.enterText(amount, '500.25');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      final updated = (await repository.load()).expenses.single;
      expect(updated.id, original.id);
      expect(updated.createdAt, original.createdAt);
      expect(updated.amountPaise, 50025);
      expect(find.text('Expense details'), findsOneWidget);
      await tester.ensureVisible(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete expense'));
      await tester.pumpAndSettle();
      expect((await repository.load()).expenses, isEmpty);
      expect(find.text('Unrecorded today'), findsOneWidget);
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      expect(find.text('0 results'), findsOneWidget);
      await tester.tap(find.byTooltip('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('No spending to analyze'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
