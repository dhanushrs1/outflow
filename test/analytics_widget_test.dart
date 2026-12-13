import 'package:outflow/features/profile/data/preference_store.dart';

import 'support/memory_preferences.dart';

import 'package:outflow/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:outflow/app/app.dart';
import 'package:outflow/features/expenses/application/expense_providers.dart';
import 'package:outflow/features/expenses/data/demo_expense_repository.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/analytics/presentation/widgets/category_breakdown.dart';
import 'package:outflow/features/analytics/presentation/widgets/spending_trend.dart';

void main() {
  final now = DateTime(2026, 12, 12, 18);
  testWidgets(
    'Analytics renders derived summaries, interactive charts, and coverage',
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
      await tester.tap(find.byTooltip('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('RECORDED SPENDING'), findsOneWidget);
      expect(find.byType(SpendingTrend), findsOneWidget);
      expect(find.byType(CategoryBreakdown), findsOneWidget);
      await tester.ensureVisible(find.text('Food & Dining').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food & Dining').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Food & Dining:'), findsOneWidget);
      await tester.ensureVisible(find.text('Recording consistency'));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(find.textContaining('coverage'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'empty Analytics exposes no invented averages or category chart',
    (tester) async {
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
      await tester.tap(find.byTooltip('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('No spending to analyze'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));
      expect(find.byType(CategoryBreakdown), findsNothing);
      expect(find.text('0.0% coverage'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
