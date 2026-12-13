import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_router.dart';
import '../../../core/config/app_config.dart';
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
  bool _showSearch = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters(HistoryQuery query) async {
    final filters = await showHistoryFilters(context, query.filters);
    if (filters != null) {
      ref
          .read(historyQueryProvider.notifier)
          .setQuery(query.withFilters(filters));
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(appNowProvider);
    final query = ref.watch(historyQueryProvider);
    final result = ref.watch(historyResultProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    void setQuery(HistoryQuery value) =>
        ref.read(historyQueryProvider.notifier).setQuery(value);

    return ScreenContainer(
      title: 'History',
      description: ref.watch(appConfigProvider).preview
          ? 'In-memory demo · Changes reset on restart.'
          : null,
      onRefresh: () => ref.read(expenseLedgerProvider.notifier).refresh(),
      actions: [
        IconButton(
          tooltip: 'Search transactions',
          onPressed: () => setState(() => _showSearch = !_showSearch),
          icon: Icon(
            _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
          ),
        ),
        IconButton(
          tooltip: 'Filters (${query.filters.count})',
          onPressed: () => _openFilters(query),
          icon: Badge(
            isLabelVisible: query.filters.count > 0,
            label: Text('${query.filters.count}'),
            child: const Icon(Icons.filter_list_rounded),
          ),
        ),
      ],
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formatDate(date),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          formatRupees(
                            snapshot.value.groups[date]!.fold<int>(
                              0,
                              (sum, item) => sum + item.amountPaise,
                            ),
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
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
            message: 'Please check your internet connection and try again.',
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
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _FilterPill(
                    label: query.filters.category?.label ?? 'Category',
                    active: query.filters.category != null,
                    onTap: () => _openFilters(query),
                  ),
                  _FilterPill(
                    label: query.filters.payment?.label ?? 'Payment',
                    active: query.filters.payment != null,
                    onTap: () => _openFilters(query),
                  ),
                  if (query.filters.minPaise != null ||
                      query.filters.maxPaise != null)
                    _FilterPill(
                      label:
                          '${query.filters.minPaise == null ? 'Any' : formatRupees(query.filters.minPaise!)} – ${query.filters.maxPaise == null ? 'Any' : formatRupees(query.filters.maxPaise!)}',
                      active: true,
                      onTap: () => _openFilters(query),
                    ),
                  if (query.search.isNotEmpty || query.filters.count > 0)
                    ActionChip(
                      label: const Text('Clear'),
                      onPressed: () {
                        _search.clear();
                        setQuery(const HistoryQuery());
                      },
                    ),
                ],
              ),
              if (_showSearch || query.search.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    labelText: 'Search transactions',
                    hintText: 'Category, note or payment method',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (value) => setQuery(query.withSearch(value)),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              const RepaintBoundary(child: SpendingHeatmap()),
              const SizedBox(height: AppSpacing.lg),
              ClipRRect(
                borderRadius: AppRadius.card,
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        DashboardTokens.hero,
                        DashboardTokens.heroSecondary,
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: SvgPicture.asset(
                          'assets/svg/hero_wave.svg',
                          fit: BoxFit.cover,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total in ${query.period.label}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: DashboardTokens.heroMuted,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    formatRupees(data.totalPaise),
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: DashboardTokens.onHero,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '${data.expenses.length} transactions · ${data.zeroDays} zero days',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: DashboardTokens.heroMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => context.go(AppRoutes.analytics),
                                child: const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: DashboardTokens.hero,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SectionHeading(title: '${data.expenses.length} results'),
                  if (data.recordedDays > 0)
                    Text(
                      '${data.recordedDays} spending days',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (data.expenses.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  svgAsset: 'assets/svg/empty_no_records.svg',
                  title: query.search.isNotEmpty || query.filters.count > 0
                      ? 'No matching transactions'
                      : 'No records for this period',
                  message: 'There are no expenses or zero-spending days in the selected period.',
                  action: PrimaryButton(
                    label: 'Add Expense',
                    icon: Icons.add_rounded,
                    onPressed: () => context.go(AppRoutes.addExpense),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: active ? colors.primaryContainer : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: active ? colors.primary : colors.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md - 2,
            vertical: AppSpacing.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: active ? colors.onPrimaryContainer : colors.onSurface,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: active
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
