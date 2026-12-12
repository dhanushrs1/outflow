import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../../expenses/application/expense_providers.dart';
import '../../../expenses/domain/expense_ledger.dart';
import '../../../expenses/domain/expense.dart';
import '../../../expenses/presentation/widgets/expense_transaction_row.dart';

class DayDetailsSheet extends ConsumerStatefulWidget {
  const DayDetailsSheet({
    super.key,
    required this.date,
    required this.onAdd,
    required this.onOpenExpense,
  });
  final DateTime date;
  final VoidCallback onAdd;
  final ValueChanged<String> onOpenExpense;
  @override
  ConsumerState<DayDetailsSheet> createState() => _DayDetailsSheetState();
}

class _DayDetailsSheetState extends ConsumerState<DayDetailsSheet> {
  bool _busy = false;
  Future<void> _changeZero(bool remove) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          remove ? 'Remove zero-spending marker?' : 'Confirm zero spending?',
        ),
        content: Text(
          remove
              ? 'This date will become unrecorded.'
              : 'Confirm you spent nothing on ${formatDate(widget.date)}. This records an explicit zero-spending day.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final controller = ref.read(expenseLedgerProvider.notifier);
      if (remove) {
        await controller.removeZeroDay(widget.date);
      } else {
        await controller.markZeroDay(widget.date);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              remove
                  ? 'Zero-spending marker removed'
                  : 'Zero spending confirmed',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update this day. Please check its records and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(appNowProvider);
    final state = ref.watch(expenseLedgerProvider);
    return state.when(
      loading: () => const LoadingState(),
      error: (error, stack) => ErrorState(
        message: 'Could not load this date.',
        onRetry: () => ref.invalidate(expenseLedgerProvider),
      ),
      data: (ledger) {
        final day = ledger.day(widget.date, now);
        final records =
            ledger.expenses
                .where(
                  (expense) => calendarDate(expense.occurredAt) == day.date,
                )
                .toList()
              ..sort(compareExpenses);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: SectionHeading(title: formatDate(day.date))),
                  IconButton(
                    tooltip: 'Close day details',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(day.statusLabel),
              const SizedBox(height: AppSpacing.md),
              Text(
                day.isComparable
                    ? formatRupees(day.totalPaise)
                    : 'No confirmed amount',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text('${day.count} expenses'),
              const SizedBox(height: AppSpacing.lg),
              if (day.status == DailySpendingStatus.future)
                const Text('Future dates cannot be changed.')
              else
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: day.count > 0
                          ? 'Add another expense'
                          : 'Add expense for this date',
                      onPressed: _busy ? null : widget.onAdd,
                    ),
                    if (day.status == DailySpendingStatus.unrecorded)
                      SecondaryButton(
                        label: 'Mark as zero spending',
                        onPressed: _busy ? null : () => _changeZero(false),
                      ),
                    if (day.status == DailySpendingStatus.confirmedZero)
                      SecondaryButton(
                        label: 'Remove zero-spending marker',
                        onPressed: _busy ? null : () => _changeZero(true),
                      ),
                  ],
                ),
              if (records.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                const SectionHeading(title: 'Transactions'),
                for (final expense in records)
                  ExpenseTransactionRow(
                    expense: expense,
                    today: calendarDate(now),
                    onTap: () => widget.onOpenExpense(expense.id),
                  ),
              ],
              if (day.status == DailySpendingStatus.unrecorded) ...[
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'No expenses or zero-spending confirmation recorded.',
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        );
      },
    );
  }
}
