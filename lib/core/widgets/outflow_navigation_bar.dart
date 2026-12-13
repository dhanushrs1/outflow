import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class OutflowNavigationBar extends StatelessWidget {
  const OutflowNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _destinations = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'History',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
    (label: 'Add', icon: Icons.add_rounded, selectedIcon: Icons.add_rounded),
    (
      label: 'Analytics',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
    ),
    (
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outline)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(_destinations.length, (index) {
              final destination = _destinations[index];
              final selected = index == selectedIndex;
              final center = index == 2;
              if (center) {
                return Expanded(
                  child: Center(
                    heightFactor: 1,
                    child: Semantics(
                      selected: selected,
                      button: true,
                      onTap: () => onSelected(index),
                      label: 'Add expense',
                      child: ExcludeSemantics(
                        child: Tooltip(
                          message: 'Add expense',
                          child: Material(
                            color: colors.primary,
                            shape: const CircleBorder(),
                            elevation: 3,
                            shadowColor: colors.primary.withValues(alpha: 0.35),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => onSelected(index),
                              child: SizedBox(
                                width: AppSpacing.xxl,
                                height: AppSpacing.xxl,
                                child: Icon(
                                  Icons.add_rounded,
                                  color: colors.onPrimary,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }
              final foreground = selected
                  ? colors.primary
                  : colors.onSurfaceVariant;
              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  onTap: () => onSelected(index),
                  label: destination.label,
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: destination.label,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: AppRadius.control,
                        child: InkWell(
                          borderRadius: AppRadius.control,
                          onTap: () => onSelected(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                              horizontal: AppSpacing.xs,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  selected
                                      ? destination.selectedIcon
                                      : destination.icon,
                                  color: foreground,
                                  size: AppSpacing.lg,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  destination.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: foreground,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
