import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/foundation_components.dart';
import '../application/auth_providers.dart';
import '../../profile/presentation/privacy_information.dart';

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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: AppSpacing.contentWidth,
                  minHeight: (constraints.maxHeight - AppSpacing.xxl).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: SvgPicture.asset(
                            'assets/svg/outflow_mark.svg',
                            width: AppSpacing.xxl,
                            height: AppSpacing.xxl,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Outflow',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      'Know where\nit goes.',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'A little clarity for your everyday spending.',
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    const Text('Your records. Your account.'),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Sign in to record expenses and keep them in sync.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryButton(
                        label: auth.busy
                            ? 'Connecting...'
                            : 'Continue with Google',
                        onPressed: auth.busy
                            ? null
                            : () => ref.read(authActionsProvider).signIn(),
                      ),
                    ),
                    if (auth.busy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                        child: LinearProgressIndicator(),
                      ),
                    if (auth.message != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            auth.message!,
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Stay signed in on this device. No daily login needed.',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PrivacyInformation(),
                        ),
                      ),
                      child: const Text('How your data is handled'),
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
