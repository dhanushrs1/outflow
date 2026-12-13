import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/core/backend/cloud_api.dart';
import 'package:outflow/core/config/app_config.dart';
import 'package:outflow/core/theme/app_theme.dart';
import 'package:outflow/core/widgets/outflow_navigation_bar.dart';
import 'package:outflow/features/authentication/application/auth_providers.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/history/domain/heatmap_calendar.dart';
import 'package:outflow/features/profile/application/preference_providers.dart';
import 'package:outflow/features/profile/application/profile_providers.dart';
import 'package:outflow/features/profile/data/account_repository.dart';
import 'package:outflow/features/profile/data/preference_store.dart';
import 'package:outflow/features/profile/data/profile_repository.dart';
import 'package:outflow/features/profile/presentation/profile_screen.dart';
import 'package:outflow/features/profile/presentation/widgets/settings_row.dart';

import 'auth_session_test.dart' show FakeAuth;
import 'auth_widget_test.dart' show IdentityProfiles;
import 'support/memory_preferences.dart';

class AccountDeletion extends Fake implements AccountRepository {
  int calls = 0;
  @override
  Future<void> deleteAccount(String expectedOwner) async {
    calls++;
    throw const CloudFailure(
      'Account deletion is unavailable: backend function has not been deployed.',
    );
  }
}

class ClearableLedger extends DemoExpenseRepository {
  ClearableLedger(super.initial);
  int clears = 0;
  @override
  Future<ExpenseLedger> clearAll() {
    clears++;
    return super.clearAll();
  }
}

final now = DateTime(2026, 12, 12);
ExpenseLedger ownedLedger() => ExpenseLedger(
  expenses: [
    Expense(
      id: 'a',
      userId: 'alice',
      amountPaise: 12345,
      category: ExpenseCategory.food,
      paymentMethod: PaymentMethod.cash,
      occurredAt: now,
    ),
  ],
  zeroDays: [DateTime(2026, 12, 11)],
);
Future<ProviderContainer> openProfile(
  WidgetTester tester, {
  UserIdentity user = const UserIdentity(
    id: 'alice',
    displayName: 'Alice Sharma',
    email: 'alice@example.test',
    provider: 'google',
  ),
  bool preview = false,
  ClearableLedger? repository,
  AccountDeletion? deletion,
}) async {
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(AppConfig(preview: preview)),
      preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
      authViewProvider.overrideWithValue(
        AuthView(phase: SessionPhase.authenticated, user: user),
      ),
      profileRepositoryProvider.overrideWithValue(IdentityProfiles()),
      expenseRepositoryProvider.overrideWithValue(
        repository ?? ClearableLedger(ownedLedger()),
      ),
      accountRepositoryProvider.overrideWithValue(
        deletion ?? AccountDeletion(),
      ),
      appVersionProvider.overrideWith((ref) async => '1.0.0 (1)'),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const Scaffold(body: ProfileScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder row(String label) => find.widgetWithText(SettingsRow, label);
Future<void> tapRow(WidgetTester tester, String label) async {
  await tester.ensureVisible(row(label));
  await tester.pumpAndSettle();
  await tester.tap(row(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'real identity, lifetime records, account date, version and provider render',
    (tester) async {
      await openProfile(
        tester,
        user: UserIdentity(
          id: 'alice',
          displayName: 'Alice Sharma',
          email: 'alice@example.test',
          provider: 'google',
          createdAt: DateTime.utc(2025, 2, 3),
        ),
      );
      expect(find.text('Alice Sharma'), findsOneWidget);
      expect(find.text('AS'), findsOneWidget);
      expect(find.text('alice@example.test'), findsOneWidget);
      expect(find.text('Provider: Google'), findsOneWidget);
      expect(find.textContaining('3 Feb 2025'), findsOneWidget);
      expect(find.text('₹123.45'), findsOneWidget);
      expect(find.text('1.0.0 (1)'), findsOneWidget);
      expect(find.text('Confirmed zero-spending days'), findsOneWidget);
    },
  );
  testWidgets(
    'missing fields use honest fallbacks and preview disables cloud actions',
    (tester) async {
      await openProfile(tester, user: const UserIdentity(id: 'alice'));
      expect(find.text('Your account'), findsOneWidget);
      expect(find.text('Email unavailable'), findsOneWidget);
      expect(find.text('Provider: Unavailable'), findsOneWidget);
      await openProfile(
        tester,
        preview: true,
        user: const UserIdentity(id: 'preview', displayName: 'Alex'),
      );
      expect(find.text('Development preview'), findsOneWidget);
      expect(find.text('Alex'), findsNothing);
      expect(find.text('₹123.45'), findsNothing);
      for (final title in [
        'Export expense records',
        'Delete all expense data',
        'Delete account',
      ]) {
        expect(tester.widget<SettingsRow>(row(title)).onTap, isNull);
      }
    },
  );
  testWidgets(
    'destructive cancellation and typed confirmation protect the ledger',
    (tester) async {
      final repository = ClearableLedger(ownedLedger());
      final container = await openProfile(tester, repository: repository);
      await tapRow(tester, 'Delete all expense data');
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Delete all data'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.clears, 0);
      await tapRow(tester, 'Delete all expense data');
      await tester.enterText(find.byType(TextField), 'DELETE DATA');
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Delete all data'));
      await tester.pumpAndSettle();
      expect(repository.clears, 1);
      expect(
        container.read(expenseLedgerProvider).requireValue.expenses,
        isEmpty,
      );
      expect(
        container.read(expenseLedgerProvider).requireValue.zeroDays,
        isEmpty,
      );
      expect(
        find.text('All expense data deleted. Your account is still active.'),
        findsOneWidget,
      );
    },
  );
  testWidgets('undeployed deletion reports failure and keeps account data', (
    tester,
  ) async {
    final deletion = AccountDeletion();
    final repository = ClearableLedger(ownedLedger());
    await openProfile(tester, repository: repository, deletion: deletion);
    await tapRow(tester, 'Delete account');
    await tester.enterText(find.byType(TextField), 'DELETE ACCOUNT');
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Delete account'));
    await tester.pumpAndSettle();
    expect(deletion.calls, 1);
    expect((await repository.load()).expenses, isNotEmpty);
    expect(
      find.textContaining('backend function has not been deployed'),
      findsOneWidget,
    );
    expect(find.text('Alice Sharma'), findsOneWidget);
  });
  testWidgets(
    'theme changes across destinations and stored defaults prefill new forms',
    (tester) async {
      final store = MemoryPreferences()
        ..values[expensePreferenceKey('preview')] = jsonEncode(
          const ExpensePreferences(
            category: ExpenseCategory.groceries,
            payment: PaymentMethod.upi,
          ).toJson(),
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            preferenceStoreProvider.overrideWithValue(store),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tapRow(tester, 'Theme');
      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(OutflowNavigationBar))).brightness,
        Brightness.dark,
      );
      expect(store.values[appearanceKey], 'dark');
      await tester.tap(find.byTooltip('Add expense'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'UPI'))
            .selected,
        isTrue,
      );
      final category = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((widget) => widget.properties.label == 'Groceries')
          .single;
      expect(category.properties.selected, isTrue);
      expect(
        Theme.of(tester.element(find.byType(OutflowNavigationBar))).brightness,
        Brightness.dark,
      );
    },
  );
  testWidgets(
    'sign-out cancellation is safe and confirmation returns to login',
    (tester) async {
      final gateway = FakeAuth()
        ..restoration.complete(
          const UserIdentity(id: 'alice', displayName: 'Alice'),
        );
      addTearDown(gateway.events.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            authGatewayProvider.overrideWithValue(gateway),
            profileRepositoryProvider.overrideWithValue(IdentityProfiles()),
            expenseRepositoryProvider.overrideWithValue(
              ClearableLedger(ownedLedger()),
            ),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tapRow(tester, 'Sign out');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(gateway.signOutCalls, 0);
      await tapRow(tester, 'Sign out');
      await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(gateway.signOutCalls, 1);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Alice'), findsNothing);
    },
  );
  testWidgets(
    'account switching loads a fresh identity and its own preferences',
    (tester) async {
      final gateway = FakeAuth()
        ..restoration.complete(
          const UserIdentity(id: 'alice', displayName: 'Alice'),
        )
        ..nextUser = const UserIdentity(id: 'bob', displayName: 'Bob');
      addTearDown(gateway.events.close);
      final store = MemoryPreferences()
        ..values[expensePreferenceKey('alice')] = jsonEncode(
          const ExpensePreferences(category: ExpenseCategory.groceries)
              .toJson(),
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(store),
            authGatewayProvider.overrideWithValue(gateway),
            profileRepositoryProvider.overrideWithValue(IdentityProfiles()),
            expenseRepositoryProvider.overrideWith(
              (ref) => ClearableLedger(
                ref.watch(authSessionProvider).user?.id == 'alice'
                    ? ownedLedger()
                    : ExpenseLedger(),
              ),
            ),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);
      await tapRow(tester, 'Switch Google account');
      await tester.tap(find.widgetWithText(TextButton, 'Switch account'));
      await tester.pumpAndSettle();
      expect(gateway.signOutCalls, 1);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Alice'), findsNothing);
      expect(find.text('₹123.45'), findsNothing);
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsNothing);
      expect(find.text('No default'), findsNWidgets(2));
    },
  );
  for (final brightness in Brightness.values) {
    testWidgets(
      'profile and dialogs fit narrow large text in ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await openProfile(tester);
        await tapRow(tester, 'Heatmap thresholds');
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tapRow(tester, 'Privacy information');
        expect(find.text('Your data'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'History uses saved thresholds and invalid threshold edits cannot save',
    (tester) async {
      final store = MemoryPreferences()
        ..values[expensePreferenceKey('preview')] = jsonEncode(
          const ExpensePreferences(
            thresholds: SpendingThresholds(
              level1Max: 10000,
              level2Max: 20000,
              level3Max: 30000,
            ),
          ).toJson(),
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            preferenceStoreProvider.overrideWithValue(store),
            appNowProvider.overrideWithValue(now),
            expenseRepositoryProvider.overrideWithValue(
              ClearableLedger(ownedLedger()),
            ),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      expect(
        find.byTooltip(
          '12 Dec 2026. Recorded spending. ₹123.45. Intensity 2 of 4',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tapRow(tester, 'Heatmap thresholds');
      await tester.enterText(find.byType(TextField).at(0), '300');
      await tester.tap(find.text('Save thresholds'));
      await tester.pumpAndSettle();
      expect(
        find.text('Each amount must be greater than the previous amount.'),
        findsOneWidget,
      );
      expect(find.text('Save thresholds'), findsOneWidget);
      expect(
        jsonDecode(
          store.values[expensePreferenceKey('preview')]!,
        )['thresholds'],
        [10000, 20000, 30000],
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );
}
