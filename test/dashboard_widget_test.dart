import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'package:outflow/core/config/app_config.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/expenses/domain/expense_repository.dart';
import 'package:outflow/features/home/presentation/dashboard_providers.dart';
import 'package:outflow/features/home/presentation/widgets/dashboard_quick_actions.dart';
import 'package:outflow/features/home/presentation/widgets/weekly_spending_chart.dart';

final fixedNow = DateTime(2026, 12, 12, 18);
Future<void> openDashboard(
  WidgetTester tester,
  ExpenseRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
        appConfigProvider.overrideWithValue(const AppConfig.preview()),
        dashboardNowProvider.overrideWithValue(fixedNow),
        expenseRepositoryProvider.overrideWithValue(repository),
      ],
      child: const OutflowApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'normal dashboard renders consistent sample totals and disallows zero',
    (tester) async {
      await openDashboard(tester, DemoExpenseRepository.seeded(fixedNow));
      expect(find.text('Alex'), findsOneWidget);
      expect(find.text('Demo dashboard · Sample data only'), findsOneWidget);
      expect(find.text('₹850.00'), findsOneWidget);
      expect(find.text('4 expenses recorded today'), findsOneWidget);
      expect(find.text('₹200.00 more than yesterday'), findsOneWidget);
      final quickActions = find.byType(DashboardQuickActions);
      await reveal(tester, quickActions);
      final zero = find.widgetWithText(
        OutlinedButton,
        'Mark today as zero spending',
      );
      expect(tester.widget<OutlinedButton>(zero).onPressed, isNull);
      expect(
        find.text(
          'Today already has expenses, so it cannot be marked as zero spending.',
        ),
        findsOneWidget,
      );
      await reveal(tester, find.text('Recent transactions'));
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your daily spending story'), findsOneWidget);
    },
  );

  testWidgets(
    'zero action cancels safely, then confirms in memory with clear feedback',
    (tester) async {
      final repository = DemoExpenseRepository(ExpenseLedger());
      await openDashboard(tester, repository);
      expect(
        find.text('No expenses recorded · Day unrecorded'),
        findsOneWidget,
      );
      await reveal(tester, find.byType(DashboardQuickActions));
      await tester.tap(find.text('Mark today as zero spending'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await repository.load()).zeroDays, isEmpty);
      await tester.tap(find.text('Mark today as zero spending'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm zero spending'));
      await tester.pumpAndSettle();
      expect(
        (await repository.load()).day(fixedNow, fixedNow).status,
        DailySpendingStatus.confirmedZero,
      );
      expect(find.text('Today is marked as zero spending'), findsOneWidget);
      expect(find.text('Today is confirmed as zero spending'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Zero spending confirmed'),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('empty history encourages first recording without fake totals', (
    tester,
  ) async {
    await openDashboard(tester, DemoExpenseRepository(ExpenseLedger()));
    expect(find.text('₹0.00'), findsNWidgets(3));
    expect(find.text('4 expenses recorded today'), findsNothing);
    expect(find.text('Start with your first expense'), findsOneWidget);
    await reveal(tester, find.text('Record your first expense'));
    await tester.tap(find.text('Record your first expense'));
    await tester.pumpAndSettle();
    expect(find.text('Add expense'), findsOneWidget);
  });

  testWidgets('no expenses today can coexist with previous spending', (
    tester,
  ) async {
    final seeded = await DemoExpenseRepository.seeded(fixedNow).load();
    final ledger = ExpenseLedger(
      expenses: seeded.expenses.where(
        (expense) => calendarDate(expense.occurredAt) != calendarDate(fixedNow),
      ),
      zeroDays: seeded.zeroDays,
    );
    await openDashboard(tester, DemoExpenseRepository(ledger));
    expect(find.text('No expenses recorded · Day unrecorded'), findsOneWidget);
    expect(find.text('Start with your first expense'), findsNothing);
    expect(find.textContaining('than yesterday'), findsNothing);
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets('already confirmed zero day renders honestly', (tester) async {
    await openDashboard(
      tester,
      DemoExpenseRepository(ExpenseLedger(zeroDays: [fixedNow])),
    );
    expect(find.text('Today is confirmed as zero spending'), findsOneWidget);
    expect(find.text('No expenses recorded · Day unrecorded'), findsNothing);
    expect(find.text('Zero spending confirmed'), findsOneWidget);
  });

  testWidgets(
    'chart taps distinguish unrecorded, zero, future, and recorded days',
    (tester) async {
      await openDashboard(tester, DemoExpenseRepository.seeded(fixedNow));
      await reveal(tester, find.byType(WeeklySpendingChart));
      final chart = find.byType(WeeklySpendingChart);
      await tester.tap(find.descendant(of: chart, matching: find.text('Tue')));
      await tester.pumpAndSettle();
      expect(find.text('8 Dec 2026 · Unrecorded'), findsOneWidget);
      await tester.tap(find.descendant(of: chart, matching: find.text('Thu')));
      await tester.pumpAndSettle();
      expect(
        find.text('10 Dec 2026 · ₹0.00 · Confirmed zero spending'),
        findsOneWidget,
      );
      await tester.tap(find.descendant(of: chart, matching: find.text('Sun')));
      await tester.pumpAndSettle();
      expect(find.text('13 Dec 2026 · Future date'), findsOneWidget);
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      expect(find.text('13 Dec 2026 · Future date'), findsOneWidget);
    },
  );

  testWidgets('profile avatar navigates to existing Profile screen', (
    tester,
  ) async {
    await openDashboard(tester, DemoExpenseRepository(ExpenseLedger()));
    await tester.tap(find.byTooltip('Open Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Development preview'), findsOneWidget);
  });

  testWidgets(
    'loading and recoverable error states do not fabricate statistics',
    (tester) async {
      final repository = ControlledRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            dashboardNowProvider.overrideWithValue(fixedNow),
            expenseRepositoryProvider.overrideWithValue(repository),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pump();
      expect(find.text('Loading your dashboard…'), findsOneWidget);
      expect(find.text('TOTAL SPENT TODAY'), findsNothing);
      repository.pending.completeError(StateError('Simulated failure'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Could not reach your expenses. Check your internet connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('₹850.00'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Start with your first expense'), findsOneWidget);
      expect(repository.loads, 2);
    },
  );

  testWidgets(
    'reduced motion disables chart animation and content remains usable',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openDashboard(tester, DemoExpenseRepository.seeded(fixedNow));
      final containers = tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(WeeklySpendingChart),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        containers.every((widget) => widget.duration == Duration.zero),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

class ControlledRepository extends DemoExpenseRepository {
  ControlledRepository() : super(ExpenseLedger());
  final pending = Completer<ExpenseLedger>();
  int loads = 0;
  @override
  Future<ExpenseLedger> load() {
    loads++;
    return loads == 1 ? pending.future : Future.value(ExpenseLedger());
  }

  @override
  Future<ExpenseLedger> markZeroSpendingDay(
    DateTime date,
    DateTime now,
  ) async => ExpenseLedger().confirmZeroDay(date, now);
}
