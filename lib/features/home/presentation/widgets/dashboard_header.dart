import '../../../../core/config/app_config.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profile/data/profile_repository.dart';
import '../../../authentication/application/auth_providers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/tokens.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key, required this.now});
  final DateTime now;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user =
        ref.watch(userProfileProvider).value ??
        ref.watch(authViewProvider).user;
    final theme = Theme.of(context);
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    user?.name ?? 'Your account',
                    style: theme.textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Open Profile',
              onPressed: () => context.go(AppRoutes.profile),
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surface,
                minimumSize: const Size.square(AppSpacing.xxl),
              ),
              icon: user?.safeAvatar != null
                  ? ClipOval(
                      child: Image.network(
                        user!.safeAvatar!,
                        width: AppSpacing.xl,
                        height: AppSpacing.xl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            const Icon(Icons.person_outline),
                      ),
                    )
                  : Text(
                      (user?.name ?? 'O').substring(0, 1).toUpperCase(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ref.watch(appConfigProvider).preview
              ? 'Demo dashboard · Sample data only'
              : 'Your spending, at a glance',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
