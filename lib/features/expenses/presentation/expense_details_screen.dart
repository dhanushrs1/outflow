import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/foundation_components.dart';
import '../application/expense_providers.dart';
import 'category_style.dart';

class ExpenseDetailsScreen extends ConsumerStatefulWidget {
  const ExpenseDetailsScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ExpenseDetailsScreen> createState() =>
      _ExpenseDetailsScreenState();
}

class _ExpenseDetailsScreenState extends ConsumerState<ExpenseDetailsScreen> {
  bool _deleting = false;
  bool _confirming = false;
  Future<void> _delete() async {
    if (_confirming || _deleting) return;
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this expense?'),
        content: const Text(
          'This deletes the expense. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete expense'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(expenseLedgerProvider.notifier).delete(widget.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Expense deleted')));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete this expense. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(expenseLedgerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Expense details')),
      body: state.when(
        loading: () => const LoadingState(),
        error: (error, stack) => ErrorState(
          message: 'Could not load this expense.',
          onRetry: () => ref.invalidate(expenseLedgerProvider),
        ),
        data: (ledger) {
          final expense = ledger.expenses
              .where((expense) => expense.id == widget.id)
              .firstOrNull;
          if (expense == null) {
            return const Center(child: Text('This expense no longer exists.'));
          }
          return ScreenContainer(
            title: formatRupees(expense.amountPaise),
            description: 'Your recorded expense',
            children: [
              Icon(
                categoryIcon(expense.category),
                color: categoryColor(
                  expense.category,
                  Theme.of(context).brightness,
                ),
                size: AppSpacing.xl,
              ),
              const SizedBox(height: AppSpacing.md),
              SectionHeading(title: expense.category.label),
              Text(expense.paymentMethod.label),
              const SizedBox(height: AppSpacing.md),
              Text(formatDate(expense.occurredAt)),
              const SizedBox(height: AppSpacing.md),
              Text(expense.note ?? 'No note added.'),
              const SizedBox(height: AppSpacing.xl),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PrimaryButton(
                    label: 'Edit expense',
                    onPressed: _deleting
                        ? null
                        : () => context.push('/expense/${expense.id}/edit'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: _deleting ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(_deleting ? 'Deleting…' : 'Delete'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
