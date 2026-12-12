import 'package:material_ui/material_ui.dart';
import 'package:outflow/core/widgets/foundation_components.dart';
import 'package:outflow/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/core/config/app_config.dart';
import 'package:outflow/features/expenses/domain/expense.dart';
import 'package:outflow/features/expenses/domain/expense_ledger.dart';
import 'package:outflow/features/history/domain/history_query.dart';
import 'package:outflow/core/utils/date_period.dart';

void main() {
  testWidgets(
    'long transaction slivers build lazily and scroll to later records',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ScreenContainer(
              title: 'History',
              description: 'Transactions',
              slivers: [
                SliverList.builder(
                  itemCount: 1000,
                  itemBuilder: (context, index) =>
                      SizedBox(height: 56, child: Text('Record $index')),
                ),
              ],
              children: const [],
            ),
          ),
        ),
      );
      expect(find.text('Record 0'), findsOneWidget);
      expect(find.text('Record 999'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Record 40'),
        400,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Record 40'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test('normal entry point never enables preview through environment', () {
    expect(AppConfig.environment().preview, isFalse);
  });
  test('indexed calendar totals preserve exact paise and daily states', () {
    final today = DateTime(2024, 3, 1);
    final records = List.generate(
      1000,
      (index) => Expense(
        id: '$index',
        amountPaise: 999999999,
        category: ExpenseCategory.food,
        paymentMethod: PaymentMethod.upi,
        occurredAt: DateTime(2024, 2, 29, index % 24),
      ),
    );
    final ledger = ExpenseLedger(
      expenses: records,
      zeroDays: [DateTime(2024, 2, 28)],
    );
    records.clear();
    final day = ledger.day(DateTime(2024, 2, 29, 23, 59), today);
    expect(day.totalPaise, 999999999000);
    expect(day.count, 1000);
    expect(day.status, DailySpendingStatus.recorded);
    expect(
      ledger.day(DateTime(2024, 2, 28), today).status,
      DailySpendingStatus.confirmedZero,
    );
    expect(ledger.day(today, today).status, DailySpendingStatus.unrecorded);
    expect(
      ledger.day(DateTime(2024, 3, 2), today).status,
      DailySpendingStatus.future,
    );
    final history = HistoryResult(
      ledger,
      const HistoryQuery(period: SpendingPeriod.allTime),
      today,
    );
    expect(history.groups.length, 1);
    expect(history.totalPaise, day.totalPaise);
    expect(history.expenses.length, 1000);
    expect(() => history.groups.values.single.clear(), throwsUnsupportedError);
  });
}
