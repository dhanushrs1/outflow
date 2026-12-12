import '../../../core/utils/date_period.dart';
import '../../expenses/domain/expense.dart';
import '../../expenses/domain/expense_ledger.dart';

class ExpenseFilters {
  const ExpenseFilters({
    this.category,
    this.payment,
    this.minPaise,
    this.maxPaise,
  });
  final ExpenseCategory? category;
  final PaymentMethod? payment;
  final int? minPaise;
  final int? maxPaise;
  int get count => [
    category,
    payment,
    minPaise,
    maxPaise,
  ].where((value) => value != null).length;
}

class HistoryQuery {
  const HistoryQuery({
    this.period = SpendingPeriod.thisMonth,
    this.customRange,
    this.search = '',
    this.filters = const ExpenseFilters(),
  });
  final SpendingPeriod period;
  final CalendarRange? customRange;
  final String search;
  final ExpenseFilters filters;
  HistoryQuery withSearch(String text) => HistoryQuery(
    period: period,
    customRange: customRange,
    filters: filters,
    search: text,
  );
  HistoryQuery withPeriod(SpendingPeriod value, CalendarRange? range) =>
      HistoryQuery(
        period: value,
        customRange: range,
        search: search,
        filters: filters,
      );
  HistoryQuery withFilters(ExpenseFilters value) => HistoryQuery(
    period: period,
    customRange: customRange,
    search: search,
    filters: value,
  );
}

class HistoryResult {
  HistoryResult(ExpenseLedger ledger, HistoryQuery query, DateTime now) {
    range = periodRange(query.period, now, ledger, custom: query.customRange);
    final search = query.search.trim().toLowerCase();
    expenses = List.unmodifiable(
      ledger.expenses.where((expense) {
        final filters = query.filters;
        return range.contains(expense.occurredAt) &&
            (filters.category == null ||
                expense.category == filters.category) &&
            (filters.payment == null ||
                expense.paymentMethod == filters.payment) &&
            (filters.minPaise == null ||
                expense.amountPaise >= filters.minPaise!) &&
            (filters.maxPaise == null ||
                expense.amountPaise <= filters.maxPaise!) &&
            (search.isEmpty ||
                '${expense.category.label} ${expense.note ?? ''} ${expense.paymentMethod.label} ${expense.title ?? ''}'
                    .toLowerCase()
                    .contains(search));
      }).toList()..sort(compareExpenses),
    );
    totalPaise = expenses.fold(0, (sum, expense) => sum + expense.amountPaise);
    recordedDays = expenses
        .map((expense) => calendarDate(expense.occurredAt))
        .toSet()
        .length;
    zeroDays = ledger.zeroDays.where(range.contains).length;
    final grouped = <DateTime, List<Expense>>{};
    for (final expense in expenses) {
      (grouped[calendarDate(expense.occurredAt)] ??= []).add(expense);
    }
    groups = Map.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<Expense>.unmodifiable(entry.value),
    });
  }
  late final CalendarRange range;
  late final List<Expense> expenses;
  late final int totalPaise;
  late final int recordedDays;
  late final int zeroDays;
  late final Map<DateTime, List<Expense>> groups;
}
