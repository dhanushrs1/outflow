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
    final colors = theme.colorScheme;
    final color = categoryColor(category, theme.brightness);
    return Semantics(
      selected: selected,
      button: true,
      label: category.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: selected ? colors.primary : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: selected ? colors.primary : colors.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.xxl + AppSpacing.xl + AppSpacing.md,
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
                      color: selected ? colors.onPrimary : color,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      category.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: selected ? colors.onPrimary : colors.onSurface,
                      ),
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final method in PaymentMethod.values)
          ChoiceChip(
            label: Text(method.label),
            avatar: Icon(
              paymentIcon(method),
              size: AppSpacing.md,
              color: value == method
                  ? colors.onPrimary
                  : colors.onSurfaceVariant,
            ),
            selected: value == method,
            showCheckmark: false,
            selectedColor: colors.primary,
            labelStyle: TextStyle(
              color: value == method ? colors.onPrimary : colors.onSurface,
              fontWeight: value == method ? FontWeight.w700 : FontWeight.w500,
            ),
            side: BorderSide(
              color: value == method ? colors.primary : colors.outline,
            ),
            onSelected: (_) => onChanged(method),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
          ),
      ],
    );
  }
}
