import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/config/app_config.dart';
import 'package:outflow/features/authentication/application/auth_providers.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/history/domain/heatmap_calendar.dart';
import 'package:outflow/features/profile/application/preference_providers.dart';
import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

Future<void> settlePreferences() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test(
    'theme persists across controller lifetimes and storage failure rolls back',
    () async {
      final store = MemoryPreferences();
      var container = ProviderContainer(
        overrides: [preferenceStoreProvider.overrideWithValue(store)],
      );
      container.read(appearanceControllerProvider);
      await settlePreferences();
      await container
          .read(appearanceControllerProvider.notifier)
          .setAppearance(AppAppearance.dark);
      expect(store.values[appearanceKey], 'dark');
      container.dispose();
      container = ProviderContainer(
        overrides: [preferenceStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      container.read(appearanceControllerProvider);
      await settlePreferences();
      expect(
        container.read(appearanceControllerProvider).value,
        AppAppearance.dark,
      );
      store.failWrites = true;
      await container
          .read(appearanceControllerProvider.notifier)
          .setAppearance(AppAppearance.light);
      expect(
        container.read(appearanceControllerProvider).value,
        AppAppearance.dark,
      );
      expect(container.read(appearanceControllerProvider).error, isNotNull);
    },
  );

  test('expense defaults and thresholds persist by account, with separate preview preferences', () async {
    final store = MemoryPreferences();
    ProviderContainer account(String owner, {bool preview = false}) =>
        ProviderContainer(
          overrides: [
            preferenceStoreProvider.overrideWithValue(store),
            appConfigProvider.overrideWithValue(AppConfig(preview: preview)),
            authViewProvider.overrideWithValue(
              AuthView(
                phase: SessionPhase.authenticated,
                user: UserIdentity(id: owner),
              ),
            ),
          ],
        );
    var alice = account('alice');
    alice.read(expensePreferencesProvider);
    await settlePreferences();
    await alice
        .read(expensePreferencesProvider.notifier)
        .save(
          const ExpensePreferences(
            category: ExpenseCategory.groceries,
            payment: PaymentMethod.upi,
            thresholds: SpendingThresholds(
              level1Max: 10000,
              level2Max: 20000,
              level3Max: 30000,
            ),
          ),
        );
    alice.dispose();
    alice = account('alice');
    addTearDown(alice.dispose);
    final bob = account('bob');
    addTearDown(bob.dispose);
    final preview = account('alice', preview: true);
    addTearDown(preview.dispose);
    for (final c in [alice, bob, preview]) {
      c.read(expensePreferencesProvider);
    }
    await settlePreferences();
    expect(
      alice.read(expensePreferencesProvider).value.payment,
      PaymentMethod.upi,
    );
    expect(
      alice.read(expensePreferencesProvider).value.category,
      ExpenseCategory.groceries,
    );
    expect(
      alice.read(expensePreferencesProvider).value.thresholds.intensity(15000),
      2,
    );
    expect(bob.read(expensePreferencesProvider).value.category, isNull);
    expect(preview.read(expensePreferencesProvider).value.payment, isNull);
    await alice
        .read(expensePreferencesProvider.notifier)
        .save(const ExpensePreferences());
    expect(
      jsonDecode(store.values[expensePreferenceKey('alice')]!)['category'],
      isNull,
    );
  });

  test('thresholds reject non-positive, duplicate, and descending values; malformed storage falls back', () async {
    for (final values in [
      [0, 2, 3],
      [-1, 2, 3],
      [1, 1, 3],
      [3, 2, 1],
    ]) {
      final thresholds = SpendingThresholds(
        level1Max: values[0],
        level2Max: values[1],
        level3Max: values[2],
      );
      expect(thresholds.isValid, isFalse);
      expect(
        () => ExpensePreferences.fromJson({'thresholds': values}),
        throwsFormatException,
      );
    }
    final store = MemoryPreferences()
      ..values[expensePreferenceKey('preview')] = '{broken';
    final container = ProviderContainer(
      overrides: [
        preferenceStoreProvider.overrideWithValue(store),
        appConfigProvider.overrideWithValue(const AppConfig.preview()),
      ],
    );
    addTearDown(container.dispose);
    container.read(expensePreferencesProvider);
    await settlePreferences();
    expect(container.read(expensePreferencesProvider).error, isNotNull);
    expect(
      container.read(expensePreferencesProvider).value.thresholds.isValid,
      isTrue,
    );
    await expectLater(
      container
          .read(expensePreferencesProvider.notifier)
          .save(
            const ExpensePreferences(
              thresholds: SpendingThresholds(
                level1Max: 3,
                level2Max: 2,
                level3Max: 1,
              ),
            ),
          ),
      throwsArgumentError,
    );
  });
}
