import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/foundation_components.dart';
import '../application/auth_providers.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authViewProvider, (previous, next) {
      if (next.message == null || next.message == previous?.message) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(next.message!),
              duration: const Duration(seconds: 8),
            ),
          );
      });
    });
    final auth = ref.watch(authViewProvider);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        title: 'Outflow',
        description: 'Know where it goes.',
        children: [
          Container(
            width: AppSpacing.xxl * 1.5,
            height: AppSpacing.xxl * 1.5,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: AppRadius.card,
            ),
            child: Icon(
              Icons.south_west_rounded,
              color: colors.onPrimary,
              size: AppSpacing.xl,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  title: 'A clearer picture of everyday spending.',
                ),
                SizedBox(height: AppSpacing.md),
                Text(
                  'Record expenses by hand, see your spending patterns, and keep your records in your own account.',
                ),
                SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Chip(
                      avatar: Icon(Icons.edit_outlined, size: AppSpacing.md),
                      label: Text('Manual entry'),
                    ),
                    Chip(
                      avatar: Icon(Icons.cloud_outlined, size: AppSpacing.md),
                      label: Text('Cloud sync'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: auth.busy ? 'Connecting…' : 'Continue with Google',
              onPressed: auth.busy
                  ? null
                  : () => ref.read(authActionsProvider).signIn(),
            ),
          ),
          if (auth.busy)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: LinearProgressIndicator(),
            ),
          if (auth.message != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  auth.message!,
                  style: TextStyle(color: colors.error),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Google is used to sign in. Outflow does not read SMS messages, connect to your bank, or request payment account details.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
