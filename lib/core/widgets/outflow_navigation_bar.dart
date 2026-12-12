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
              final foreground = center
                  ? colors.onPrimary
                  : selected
                  ? colors.primary
                  : colors.onSurfaceVariant;
              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  onTap: () => onSelected(index),
                  label: center ? 'Add expense' : destination.label,
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: center ? 'Add expense' : destination.label,
                      child: Material(
                        color: center
                            ? colors.primary
                            : selected
                            ? colors.primaryContainer
                            : Colors.transparent,
                        borderRadius: AppRadius.control,
                        child: InkWell(
                          borderRadius: AppRadius.control,
                          onTap: () => onSelected(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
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
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: foreground,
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
