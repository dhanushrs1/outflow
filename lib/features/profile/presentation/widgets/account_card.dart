import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/tokens.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/foundation_components.dart';
import '../../../authentication/domain/auth_gateway.dart';

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.user, required this.preview});
  final UserIdentity? user;
  final bool preview;
  @override
  Widget build(BuildContext context) {
    final identity = preview ? null : user;
    final fallback = Center(
      child: Text(
        identity?.initials ?? 'O',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.xxl,
            height: AppSpacing.xxl,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: AppRadius.control,
            ),
            child: identity?.safeAvatar == null
                ? fallback
                : ClipRRect(
                    borderRadius: AppRadius.control,
                    child: Image.network(
                      identity!.safeAvatar!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, error, stack) => fallback,
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            preview ? 'Development preview' : identity?.name ?? 'Your account',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            preview
                ? 'No Google account connected. Sample records stay in memory.'
                : identity?.email ?? 'Email unavailable',
          ),
          if (!preview) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Provider: ${identity?.provider == 'google' ? 'Google' : identity?.provider ?? 'Unavailable'}',
            ),
            if (identity?.createdAt != null)
              Text(
                'Account created ${formatDate(identity!.createdAt!.toLocal())}',
              ),
          ],
        ],
      ),
    );
  }
}
