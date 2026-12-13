import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/tokens.dart';
import '../../../authentication/application/auth_providers.dart';
import '../../../profile/data/profile_repository.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key, required this.now});
  final DateTime now;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user =
        ref.watch(userProfileProvider).value ??
        ref.watch(authViewProvider).user;
    final theme = Theme.of(context);
    final isEvening = now.hour >= 18 || now.hour < 6;
    final isDark = theme.brightness == Brightness.dark;
    final greeting = now.hour < 12
        ? 'Good morning,'
        : now.hour < 17
        ? 'Good afternoon,'
        : 'Good evening,';
    final svgAsset = (isEvening || isDark)
        ? 'assets/svg/greeting_night.svg'
        : 'assets/svg/greeting_day.svg';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SvgPicture.asset(
              'assets/svg/outflow_mark.svg',
              width: 36,
              height: 24,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Outflow', style: theme.textTheme.titleMedium),
                  Text(
                    'Know where it goes.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Open Profile',
              onPressed: () => context.go(AppRoutes.profile),
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surface,
                side: BorderSide(color: theme.colorScheme.outline),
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
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    user?.name ?? 'Your account',
                    style: theme.textTheme.headlineMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SvgPicture.asset(
                svgAsset,
                width: 112,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
        if (ref.watch(appConfigProvider).preview) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Demo dashboard · Sample data only',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
