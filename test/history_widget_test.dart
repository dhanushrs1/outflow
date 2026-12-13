import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'package:outflow/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/history/presentation/widgets/spending_heatmap.dart';

void main() {
  final now = DateTime(2026, 12, 12, 18);
  testWidgets(
    'History renders annual heatmap, searches, and applies amount filters',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferenceStoreProvider.overrideWithValue(MemoryPreferences()),
            appConfigProvider.overrideWithValue(const AppConfig.preview()),
            appNowProvider.overrideWithValue(now),
            expenseRepositoryProvider.overrideWithValue(
              DemoExpenseRepository.seeded(now),
            ),
          ],
          child: const OutflowApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      expect(find.byType(SpendingHeatmap), findsOneWidget);
      expect(
        find.text('Annual overview · 13 Dec 2025 – 12 Dec 2026'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Search transactions'));
      await tester.pumpAndSettle();
      final search = find.widgetWithText(TextField, 'Search transactions');
      await tester.ensureVisible(search);
      await tester.pumpAndSettle();
      await tester.enterText(search, 'groceries');
      await tester.pumpAndSettle();
      expect(find.text('1 results'), findsOneWidget);
      await tester.ensureVisible(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      final filters = find.byTooltip('Filters (0)');
      await tester.ensureVisible(filters);
      await tester.pumpAndSettle();
      await tester.tap(filters);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Minimum amount (₹)'),
        '500',
      );
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Filters (1)'), findsOneWidget);
      expect(find.text('3 results'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'heatmap day details remove zero marker and prefill Add Expense date',
    (tester) async {
      final repository = DemoExpenseRepository.seeded(now);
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
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      final zeroCell = find.byTooltip(RegExp(r'^10 Dec 2026\.'));
      await tester.ensureVisible(zeroCell);
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tester.tap(zeroCell);
      await tester.pumpAndSettle();
      expect(find.text('Confirmed zero spending'), findsOneWidget);
      await tester.tap(find.text('Remove zero-spending marker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(
        (await repository.load()).day(DateTime(2026, 12, 10), now).status,
        DailySpendingStatus.unrecorded,
      );
      await tester.tap(find.text('Add expense for this date'));
      await tester.pumpAndSettle();
      expect(find.text('10 Dec 2026'), findsOneWidget);
      expect(find.text('Save Expense'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
