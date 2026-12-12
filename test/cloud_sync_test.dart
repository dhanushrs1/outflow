import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/core/config/app_config.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';

class RefreshRepository extends DemoExpenseRepository {
  RefreshRepository() : super(ExpenseLedger());
  final reads = <Completer<ExpenseLedger>>[];
  int loads = 0;
  bool holdReads = false;
  @override
  Future<ExpenseLedger> load() {
    loads++;
    if (!holdReads) return super.load();
    final result = Completer<ExpenseLedger>();
    reads.add(result);
    return result.future;
  }
}

void main() {
  test('foreground refresh joins initial loading and cannot race an initial snapshot', () async {
    final repository = RefreshRepository()..holdReads = true;
    final container = ProviderContainer(
      overrides: [
        preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
        expenseRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final loading = container.read(expenseLedgerProvider.future);
    final refreshed = container.read(expenseLedgerProvider.notifier).refresh();
    expect(repository.loads, 1);
    expect(container.read(expenseLedgerProvider).isLoading, isTrue);
    repository.reads.single.complete(ExpenseLedger());
    await loading;
    await refreshed;
    expect(container.read(expenseLedgerProvider).hasValue, isTrue);
  });

  test('older refresh responses cannot replace confirmed writes or a newer refresh', () async {
    final repository = RefreshRepository();
    final now = DateTime(2026, 12, 12);
    final container = ProviderContainer(
      overrides: [
        preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
        appNowProvider.overrideWithValue(now),
        expenseRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await container.read(expenseLedgerProvider.future);
    final controller = container.read(expenseLedgerProvider.notifier);
    repository.holdReads = true;
    final stale = controller.refresh();
    await controller.create(
      ExpenseDraft(
        amountPaise: 12345,
        category: ExpenseCategory.food,
        paymentMethod: PaymentMethod.cash,
        date: now,
      ),
    );
    repository.reads[0].complete(ExpenseLedger());
    await stale;
    expect(
      container
          .read(expenseLedgerProvider)
          .requireValue
          .expenses
          .single
          .amountPaise,
      12345,
    );
    final first = controller.refresh();
    final second = controller.refresh();
    repository.reads[2].complete(ExpenseLedger(zeroDays: [now]));
    await second;
    repository.reads[1].completeError(Exception('stale failure'));
    await first;
    expect(
      container.read(expenseLedgerProvider).requireValue.zeroDays,
      contains(now),
    );
    expect(container.read(expenseLedgerProvider).hasError, isFalse);
  });

  testWidgets(
    'Home pull-to-refresh and foreground return reload the shared ledger',
    (tester) async {
      final repository = RefreshRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            expenseRepositoryProvider.overrideWithValue(repository),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.loads, 1);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(repository.loads, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(repository.loads, 3);
      expect(tester.takeException(), isNull);
    },
  );
}
