import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/core/theme/app_theme.dart';
import 'package:outflow/features/authentication/presentation/sign_in_screen.dart';
import 'package:outflow/app/bootstrap.dart';

import 'package:outflow/core/config/app_config.dart';
import 'package:outflow/core/widgets/outflow_navigation_bar.dart';
import 'package:outflow/features/authentication/application/auth_providers.dart';
import 'package:outflow/features/authentication/data/secure_session_storage.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/history/presentation/history_providers.dart';
import 'package:outflow/features/profile/data/profile_repository.dart';

import 'auth_session_test.dart' show FakeAuth;

class IdentityProfiles implements ProfileRepository {
  @override
  Future<UserIdentity> fetch(UserIdentity identity) async => identity;
}

class PendingLedger extends DemoExpenseRepository {
  PendingLedger() : super(ExpenseLedger());
  final result = Completer<ExpenseLedger>();
  @override
  Future<ExpenseLedger> load() => result.future;
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'sign-in supports narrow large text and privacy in ${dark ? "dark" : "light"} mode',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.8)),
                child: child!,
              ),
              home: const SignInScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Continue with Google'), findsOneWidget);
        final privacy = find.text('How your data is handled');
        await tester.ensureVisible(privacy);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'login layout');
        await tester.tap(privacy);
        await tester.pumpAndSettle();
        expect(find.text('Data & Privacy'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'account chooser cancellation shows a visible notice and allows retry',
    (tester) async {
      final gateway = FakeAuth();
      gateway.restoration.complete(null);
      addTearDown(gateway.events.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig()),
            authGatewayProvider.overrideWithValue(gateway),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, 'Continue with Google');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.textContaining('Google sign-in did not complete'),
        findsWidgets,
      );
      expect(gateway.signInCalls, 1);
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'missing configuration renders a clear error without invoking the SDK',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig()),
          ],
          child: const OutflowBootstrap(),
        ),
      );
      expect(find.text('Configuration required'), findsOneWidget);
      expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
      expect(find.byType(OutflowNavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'startup has no login flash; switching destroys drafts, filters, and prior data',
    (tester) async {
      final gateway = FakeAuth();
      addTearDown(gateway.events.close);
      final now = DateTime(2026, 12, 12);
      ExpenseLedger ledger(String name) => ExpenseLedger(
        expenses: [
          Expense(
            id: name,
            amountPaise: name == 'Alice' ? 12345 : 67890,
            category: ExpenseCategory.food,
            paymentMethod: PaymentMethod.cash,
            occurredAt: now,
            note: '$name private purchase',
          ),
        ],
      );
      final repositories = {
        'alice': DemoExpenseRepository(ledger('Alice')),
        'bob': DemoExpenseRepository(ledger('Bob')),
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig()),
            appNowProvider.overrideWithValue(now),
            authGatewayProvider.overrideWithValue(gateway),
            profileRepositoryProvider.overrideWithValue(IdentityProfiles()),
            expenseRepositoryProvider.overrideWith(
              (ref) => repositories[ref.watch(authSessionProvider).user!.id]!,
            ),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pump();
      expect(find.text('Continue with Google'), findsNothing);
      expect(find.byType(OutflowNavigationBar), findsNothing);
      gateway.restoration.complete(
        const UserIdentity(id: 'alice', displayName: 'Alice'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('₹123.45'), findsWidgets);
      final accountA = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Search transactions'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Alice');
      expect(accountA.read(historyQueryProvider).search, 'Alice');
      await tester.tap(find.byTooltip('Add expense'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '999');
      gateway.events.add(const UserIdentity(id: 'bob', displayName: 'Bob'));
      await tester.pumpAndSettle();
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Alice'), findsNothing);
      expect(find.text('₹123.45'), findsNothing);
      final accountB = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      expect(identical(accountA, accountB), isFalse);
      expect(accountB.read(historyQueryProvider).search, isEmpty);
      await tester.tap(find.byTooltip('Add expense'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        isEmpty,
      );
      gateway.events.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(OutflowNavigationBar), findsNothing);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a disposed account cannot publish a late ledger response', (
    tester,
  ) async {
    final gateway = FakeAuth();
    addTearDown(gateway.events.close);
    final pending = PendingLedger();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
          appConfigProvider.overrideWithValue(const AppConfig()),
          authGatewayProvider.overrideWithValue(gateway),
          profileRepositoryProvider.overrideWithValue(IdentityProfiles()),
          expenseRepositoryProvider.overrideWith(
            (ref) => ref.watch(authSessionProvider).user!.id == 'alice'
                ? pending
                : DemoExpenseRepository(ExpenseLedger()),
          ),
        ],
        child: const OutflowApp(),
      ),
    );
    gateway.restoration.complete(
      const UserIdentity(id: 'alice', displayName: 'Alice'),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    gateway.events.add(const UserIdentity(id: 'bob', displayName: 'Bob'));
    await tester.pumpAndSettle();
    pending.result.complete(
      ExpenseLedger(
        expenses: [
          Expense(
            id: 'old',
            amountPaise: 99999,
            category: ExpenseCategory.food,
            paymentMethod: PaymentMethod.cash,
            occurredAt: DateTime.now(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('₹999.99'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('secure persistence round-trips and removes SDK sessions and verifier values', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final storage = SecureSessionStorage('test-outflow-session');
    await storage.initialize();
    expect(await storage.hasAccessToken(), isFalse);
    await storage.persistSession('test-session-payload');
    expect(await storage.accessToken(), 'test-session-payload');
    final reopenedStorage = SecureSessionStorage('test-outflow-session');
    await reopenedStorage.initialize();
    expect(await reopenedStorage.accessToken(), 'test-session-payload');
    expect(await storage.hasAccessToken(), isTrue);
    await storage.removePersistedSession();
    expect(await storage.accessToken(), isNull);
    final pkce = SecurePkceStorage();
    await pkce.setItem(key: 'verifier', value: 'test-value');
    expect(await pkce.getItem(key: 'verifier'), 'test-value');
    await pkce.removeItem(key: 'verifier');
    expect(await pkce.getItem(key: 'verifier'), isNull);
  });
}
