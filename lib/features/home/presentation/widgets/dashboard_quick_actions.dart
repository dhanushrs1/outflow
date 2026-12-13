import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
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
    if (hasExpenses) return const SizedBox.shrink();
    final confirmed = widget.today.status == DailySpendingStatus.confirmedZero;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      liveRegion: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.control,
          side: BorderSide(color: colors.outline),
        ),
        child: InkWell(
          borderRadius: AppRadius.control,
          onTap: _saving || confirmed ? null : _confirm,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              children: [
                Icon(
                  confirmed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: confirmed ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _saving
                        ? 'Confirming…'
                        : confirmed
                        ? 'Zero spending confirmed for today'
                        : 'No expenses yet — mark today as ₹0',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: confirmed ? colors.primary : colors.onSurface,
                      fontWeight: confirmed ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (!confirmed && !_saving)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
