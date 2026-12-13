import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'package:outflow/core/config/app_config.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/presentation/add_expense_screen.dart';

void main() {
  final now = DateTime(2026, 12, 12, 18);
  testWidgets(
    'form validates, protects drafts, and submits only once while pending',
    (tester) async {
      final repository = SlowCreateRepository();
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
      await tester.tap(find.byTooltip('Add expense'));
      await tester.pumpAndSettle();
      final save = find.ancestor(
        of: find.text('Save Expense'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      );
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Choose a category.'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('expense-amount')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('expense-amount')),
        '250.50',
      );
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Food & Dining'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food & Dining'));
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'UPI'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'UPI'));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('expense-note')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('expense-note')),
        ' Lunch ',
      );
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pump();
      expect(repository.creates, 1);
      expect(find.text('Saving…'), findsOneWidget);
      await tester.tap(find.text('Saving…'));
      await tester.pump();
      expect(repository.creates, 1);
      repository.release.complete();
      await tester.pumpAndSettle();
      expect(find.text('₹250.50'), findsWidgets);
      expect((await repository.load()).expenses.single.note, 'Lunch');
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('form fits narrow large-text layout in ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            appNowProvider.overrideWithValue(now),
            expenseRepositoryProvider.overrideWithValue(
              DemoExpenseRepository(ExpenseLedger()),
            ),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add expense'));
      await tester.pumpAndSettle();
      expect(find.byType(AddExpenseScreen), findsOneWidget);
      await tester.ensureVisible(find.text('Save Expense'));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

class SlowCreateRepository extends DemoExpenseRepository {
  SlowCreateRepository() : super(ExpenseLedger());
  final release = Completer<void>();
  int creates = 0;
  @override
  Future<ExpenseLedger> create(ExpenseDraft draft, DateTime now) async {
    creates++;
    await release.future;
    return super.create(draft, now);
  }
}
