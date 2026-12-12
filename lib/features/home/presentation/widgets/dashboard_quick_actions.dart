import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/foundation_components.dart';
import '../../../expenses/domain/expense_ledger.dart';
import '../dashboard_providers.dart';

class DashboardQuickActions extends ConsumerStatefulWidget {
  const DashboardQuickActions({super.key, required this.today});
  final DailySpending today;
  @override
  ConsumerState<DashboardQuickActions> createState() =>
      _DashboardQuickActionsState();
}

class _DashboardQuickActionsState extends ConsumerState<DashboardQuickActions> {
  bool _saving = false;
  Future<void> _confirm() async {
    final displayedDate = widget.today.date;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('A no-spend day?'),
        content: const Text(
          'Confirm that you spent nothing today. This records an explicit zero-spending day.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm zero spending'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(dashboardLedgerProvider.notifier)
          .confirmZeroToday(displayedDate);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Today is marked as zero spending')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not mark today. Refresh and check that the day has no expenses.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExpenses = widget.today.count > 0;
    final confirmed = widget.today.status == DailySpendingStatus.confirmedZero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Quick actions'),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PrimaryButton(
              label: 'Add expense',
              onPressed: () => context.go(AppRoutes.addExpense),
            ),
            SecondaryButton(
              label: _saving
                  ? 'Confirming…'
                  : confirmed
                  ? 'Zero spending confirmed'
                  : 'Mark today as zero spending',
              onPressed: _saving || hasExpenses || confirmed ? null : _confirm,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.short,
            child: Text(
              hasExpenses
                  ? 'Today already has expenses, so it cannot be marked as zero spending.'
                  : confirmed
                  ? 'A confirmed no-spend day. Your history is up to date.'
                  : 'No records does not mean zero spending. Confirm only if you spent nothing.',
              key: ValueKey(widget.today.status),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
