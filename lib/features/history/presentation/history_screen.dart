import '../../../core/config/app_config.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/foundation_components.dart';
import '../../../core/widgets/period_selector.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/domain/expense_ledger.dart';
import '../../expenses/presentation/widgets/expense_transaction_row.dart';
import '../domain/history_query.dart';
import 'history_providers.dart';
import 'widgets/history_filter_dialog.dart';
import 'widgets/spending_heatmap.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(appNowProvider);
    final query = ref.watch(historyQueryProvider);
    final result = ref.watch(historyResultProvider);
    void setQuery(HistoryQuery value) =>
        ref.read(historyQueryProvider.notifier).setQuery(value);
    return ScreenContainer(
      title: 'History',
      description: ref.watch(appConfigProvider).preview
          ? 'Your daily spending story.\nIn-memory demo · Changes reset on restart.'
          : 'Your daily spending story.',
      onRefresh: () => ref.read(expenseLedgerProvider.notifier).refresh(),
      slivers: [
        if (result.asData case final snapshot?)
          SliverList.builder(
            itemCount: snapshot.value.expenses.length,
            itemBuilder: (context, index) {
              final expense = snapshot.value.expenses[index];
              final date = calendarDate(expense.occurredAt);
              final first =
                  index == 0 ||
                  calendarDate(snapshot.value.expenses[index - 1].occurredAt) !=
                      date;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (first) ...[
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeading(title: formatDate(date)),
                    Text(
                      formatRupees(
                        snapshot.value.groups[date]!.fold<int>(
                          0,
                          (sum, item) => sum + item.amountPaise,
                        ),
                      ),
                    ),
                  ],
                  ExpenseTransactionRow(
                    expense: expense,
                    today: calendarDate(now),
                    onTap: () => context.push('/expense/${expense.id}'),
                  ),
                ],
              );
            },
          ),
      ],
      children: [
        result.when(
          loading: () => const LoadingState(),
          error: (error, stack) => ErrorState(
            message: 'Could not reach your history. Check your internet connection and try again.',
            onRetry: () => ref.invalidate(expenseLedgerProvider),
          ),
          data: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PeriodSelector(
                value: query.period,
                range: data.range,
                today: calendarDate(now),
                onChanged: (period, range) =>
                    setQuery(query.withPeriod(period, range)),
              ),
              const SizedBox(height: AppSpacing.xl),
              const RepaintBoundary(child: SpendingHeatmap()),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeading(title: 'Selected period'),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      formatRupees(data.totalPaise),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${data.expenses.length} expenses · ${data.recordedDays} spending days',
                    ),
                    Text(
                      '${data.zeroDays} confirmed zero-spending days in period',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _search,
                decoration: const InputDecoration(
                  labelText: 'Search transactions',
                  hintText: 'Category, note or payment method',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setQuery(query.withSearch(value)),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SecondaryButton(
                    label: 'Filters (${query.filters.count})',
                    onPressed: () async {
                      final filters = await showHistoryFilters(
                        context,
                        query.filters,
                      );
                      if (filters != null) setQuery(query.withFilters(filters));
                    },
                  ),
                  TextButton(
                    onPressed: () {
                      _search.clear();
                      setQuery(const HistoryQuery());
                    },
                    child: const Text('Clear filters'),
                  ),
                ],
              ),
              if (query.filters.category != null)
                Text('Category: ${query.filters.category!.label}'),
              if (query.filters.payment != null)
                Text('Payment: ${query.filters.payment!.label}'),
              if (query.filters.minPaise != null ||
                  query.filters.maxPaise != null)
                Text(
                  'Amount: ${query.filters.minPaise == null ? 'Any' : formatRupees(query.filters.minPaise!)} – ${query.filters.maxPaise == null ? 'Any' : formatRupees(query.filters.maxPaise!)}',
                ),
              const SizedBox(height: AppSpacing.lg),
              SectionHeading(title: '${data.expenses.length} results'),
              const SizedBox(height: AppSpacing.md),
              if (data.expenses.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: query.search.isNotEmpty || query.filters.count > 0
                      ? 'No matching transactions'
                      : 'No expenses in this period',
                  message: 'Change the period or filters, inspect a date, or record an expense.',
                ),
              if (data.expenses.isEmpty)
                PrimaryButton(
                  label: 'Add expense',
                  onPressed: () => context.go('/add-expense'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
