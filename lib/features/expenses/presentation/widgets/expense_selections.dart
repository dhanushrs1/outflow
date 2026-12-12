import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../domain/expense.dart';
import '../category_style.dart';

class ExpenseCategoryPicker extends StatelessWidget {
  const ExpenseCategoryPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final ExpenseCategory? value;
  final ValueChanged<ExpenseCategory> onChanged;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = MediaQuery.textScalerOf(context).scale(1) > 1.4
          ? 1
          : constraints.maxWidth < 300
          ? 2
          : 3;
      final width =
          (constraints.maxWidth - AppSpacing.sm * (count - 1)) / count;
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final category in ExpenseCategory.values)
            SizedBox(
              width: width,
              child: _CategoryTile(
                category: category,
                selected: value == category,
                onTap: () => onChanged(category),
              ),
            ),
        ],
      );
    },
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });
  final ExpenseCategory category;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = categoryColor(category, theme.brightness);
    return Semantics(
      selected: selected,
      button: true,
      label: category.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: selected
              ? color.withValues(alpha: 0.1)
              : theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.control,
            side: BorderSide(
              color: selected ? color : theme.colorScheme.outline,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: AppRadius.control,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.xxl + AppSpacing.xl + AppSpacing.lg,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      selected
                          ? Icons.check_circle_outline_rounded
                          : categoryIcon(category),
                      color: color,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      category.label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PaymentMethodPicker extends StatelessWidget {
  const PaymentMethodPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final PaymentMethod? value;
  final ValueChanged<PaymentMethod> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      for (final method in PaymentMethod.values)
        ChoiceChip(
          label: Text(method.label),
          avatar: Icon(paymentIcon(method), size: AppSpacing.md),
          selected: value == method,
          onSelected: (_) => onChanged(method),
          padding: const EdgeInsets.all(AppSpacing.sm),
        ),
    ],
  );
}
