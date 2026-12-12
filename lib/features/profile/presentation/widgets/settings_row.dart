import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/tokens.dart';

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.onTap,
    this.destructive = false,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;
  final bool destructive;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = destructive
        ? theme.colorScheme.error
        : theme.colorScheme.onSurface;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: destructive
                ? theme.colorScheme.error.withValues(alpha: 0.08)
                : theme.colorScheme.primaryContainer,
            borderRadius: AppRadius.control,
          ),
          child: Icon(
            icon,
            color: destructive
                ? color
                : onTap == null
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(color: color),
        ),
        subtitle: subtitle == null && value == null
            ? null
            : Text([?subtitle, ?value].join('\n')),
        trailing: onTap == null
            ? null
            : const Icon(Icons.chevron_right, size: AppSpacing.lg),
        enabled: onTap != null,
        onTap: onTap,
      ),
    );
  }
}
