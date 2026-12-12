import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/expense.dart';
import '../../domain/expense_ledger.dart';
import '../category_style.dart';

class ExpenseTransactionRow extends StatelessWidget {
  const ExpenseTransactionRow({
    super.key,
    required this.expense,
    required this.today,
    this.onTap,
  });
  final Expense expense;
  final DateTime today;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = categoryColor(expense.category, theme.brightness);
    final date = calendarDate(expense.occurredAt) == today
        ? 'Today, ${formatTime(expense.occurredAt)}'
        : '${formatDate(expense.occurredAt)}, ${formatTime(expense.occurredAt)}';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppRadius.control,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth < 320 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
                  expense.amountPaise >= 100000000;
              final amount = Text(
                formatRupees(expense.amountPaise),
                style: theme.textTheme.labelLarge,
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppSpacing.xxl,
                    height: AppSpacing.xxl,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: AppRadius.control,
                    ),
                    child: Icon(
                      categoryIcon(expense.category),
                      color: color,
                      size: AppSpacing.lg,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.title ?? expense.category.label,
                          style: theme.textTheme.labelLarge,
                        ),
                        if (expense.note != null)
                          Text(
                            expense.note!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          expense.paymentMethod.label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          date,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (stacked) ...[
                          const SizedBox(height: AppSpacing.sm),
                          amount,
                        ],
                      ],
                    ),
                  ),
                  if (!stacked) ...[
                    const SizedBox(width: AppSpacing.md),
                    amount,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
