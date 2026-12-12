import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/cloud_api.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/foundation_components.dart';
import '../../authentication/application/auth_providers.dart';
import '../../expenses/application/expense_providers.dart';
import '../../expenses/domain/expense.dart';
import '../../history/domain/heatmap_calendar.dart';
import '../application/preference_providers.dart';
import '../application/profile_providers.dart';
import '../data/profile_repository.dart';
import 'privacy_information.dart';
import 'widgets/account_card.dart';
import 'widgets/settings_dialogs.dart';
import 'widgets/settings_row.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String? _message;
  Future<void> _perform(
    Future<void> Function() operation, {
    String? success,
  }) async {
    setState(() => _message = null);
    try {
      await operation();
      if (mounted && success != null) setState(() => _message = success);
    } catch (error) {
      if (mounted) setState(() => _message = cloudErrorMessage(error));
    }
  }

  Future<void> _export(bool zeroDays) => _perform(() async {
    final saved = await ref
        .read(profileActionsProvider.notifier)
        .export(zeroDays: zeroDays);
    if (mounted) {
      setState(
        () => _message = saved
            ? 'CSV saved to your chosen location.'
            : 'Export cancelled.',
      );
    }
  });
  Future<void> _clear() async {
    final confirmed = await confirmAccountAction(
      context,
      title: 'Delete all expense data?',
      message: 'This permanently removes every expense and confirmed zero-spending marker from your cloud account. Your sign-in account and profile remain. Export first if you want a copy.',
      action: 'Delete all data',
      phrase: 'DELETE DATA',
    );
    if (!confirmed || !mounted) return;
    await _perform(
      () => ref.read(profileActionsProvider.notifier).clearExpenses(),
      success: 'All expense data deleted. Your account is still active.',
    );
  }

  Future<void> _deleteAccount() async {
    final confirmed = await confirmAccountAction(
      context,
      title: 'Delete your account?',
      message: 'This permanently deletes your Outflow sign-in account, profile, expenses, and zero-spending markers. Your Google account itself is not deleted. Sign in again first if your authentication is more than five minutes old. A deployed deletion service is required.',
      action: 'Delete account',
      phrase: 'DELETE ACCOUNT',
    );
    if (!confirmed || !mounted) return;
    await _perform(
      () => ref.read(profileActionsProvider.notifier).deleteAccount(),
    );
  }

  Future<void> _authAction({required bool switching}) async {
    final confirmed = await confirmAccountAction(
      context,
      title: switching ? 'Switch Google account?' : 'Sign out of Outflow?',
      message: 'Unsaved drafts will be discarded. Your saved cloud records stay in your account.',
      action: switching ? 'Switch account' : 'Sign out',
    );
    if (!confirmed || !mounted) return;
    final commands = ref.read(authActionsProvider);
    await _perform(switching ? commands.switchAccount : commands.signOut);
  }

  Future<void> _appearance() async {
    final current = ref.read(appearanceViewProvider).value;
    final choice = await chooseSetting(context, 'Appearance', current.name, {
      for (final item in AppAppearance.values) item.name: item.label,
    });
    if (choice != null && mounted) {
      await ref
          .read(appearanceActionsProvider)
          .setAppearance(AppAppearance.values.byName(choice));
    }
  }

  Future<void> _expenseSetting({required bool payment}) async {
    final current = ref.read(expensePreferencesProvider).value;
    final choice = await chooseSetting(
      context,
      payment ? 'Preferred payment method' : 'Default category',
      (payment ? current.payment?.id : current.category?.id) ?? 'none',
      {
        'none': 'No default',
        if (payment)
          for (final value in PaymentMethod.values) value.id: value.label
        else
          for (final value in ExpenseCategory.values) value.id: value.label,
      },
    );
    if (choice == null || !mounted) return;
    await ref
        .read(expensePreferencesProvider.notifier)
        .save(
          ExpensePreferences(
            payment: payment
                ? PaymentMethod.values.where((v) => v.id == choice).firstOrNull
                : current.payment,
            category: payment
                ? current.category
                : ExpenseCategory.values
                      .where((v) => v.id == choice)
                      .firstOrNull,
            thresholds: current.thresholds,
          ),
        );
  }

  Future<void> _thresholds() async {
    final current = ref.read(expensePreferencesProvider).value;
    final selected = await showDialog<SpendingThresholds>(
      context: context,
      builder: (_) => ThresholdDialog(current: current.thresholds),
    );
    if (selected != null && mounted) {
      await ref
          .read(expensePreferencesProvider.notifier)
          .save(
            ExpensePreferences(
              payment: current.payment,
              category: current.category,
              thresholds: selected,
            ),
          );
    }
  }

  Widget _section(String title, List<Widget> rows) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(title: title),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(appConfigProvider).preview;
    final profile = ref.watch(userProfileProvider);
    final user = profile.value ?? ref.watch(authViewProvider).user;
    final preferences = ref.watch(expensePreferencesProvider);
    final appearance = ref.watch(appearanceViewProvider);
    final busy = ref.watch(profileActionsProvider);
    final canManage = !preview && user != null && !busy;
    final canSet = !preferences.loading && !preferences.saving;
    final version =
        ref.watch(appVersionProvider).value ?? 'Version unavailable';
    return ScreenContainer(
      title: 'Profile',
      description: 'Your account. Your preferences.',
      onRefresh: preview
          ? null
          : () async {
              ref.invalidate(userProfileProvider);
              await ref.read(expenseLedgerProvider.notifier).refresh();
            },
      children: [
        const SectionHeading(title: 'Account'),
        const SizedBox(height: AppSpacing.md),
        AccountCard(user: user, preview: preview),
        if (!preview && profile.isLoading) const LinearProgressIndicator(),
        if (!preview && profile.hasError)
          ErrorState(
            message: 'Profile could not load. Check your connection.',
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
        _section(
          'Spending overview',
          preview
              ? [
                  const Text(
                    'Sign in to see your lifetime account overview. Preview records are not account data.',
                  ),
                ]
              : [
                  ref
                      .watch(spendingOverviewProvider)
                      .when(
                        loading: () => const LoadingState(
                          message: 'Loading lifetime records…',
                        ),
                        error: (error, stack) => ErrorState(
                          message: 'Could not load your spending overview.',
                          onRetry: () => ref.invalidate(expenseLedgerProvider),
                        ),
                        data: (overview) => Wrap(
                          spacing: AppSpacing.lg,
                          runSpacing: AppSpacing.md,
                          children: [
                            _Statistic(
                              label: 'Recorded expenses',
                              value: '${overview.count}',
                            ),
                            _Statistic(
                              label: 'Lifetime recorded spending',
                              value: formatRupees(overview.totalPaise),
                            ),
                            _Statistic(
                              label: 'Recorded spending days',
                              value: '${overview.recordedDays}',
                            ),
                            _Statistic(
                              label: 'Confirmed zero-spending days',
                              value: '${overview.zeroDays}',
                            ),
                          ],
                        ),
                      ),
                ],
        ),
        _section('Appearance', [
          SettingsRow(
            icon: Icons.brightness_6_outlined,
            title: 'Theme',
            value: appearance.value.label,
            onTap: appearance.loading || appearance.saving ? null : _appearance,
          ),
          if (appearance.error != null) Text(appearance.error!),
        ]),
        _section('Expense preferences', [
          SettingsRow(
            icon: Icons.payments_outlined,
            title: 'Preferred payment method',
            value: preferences.value.payment?.label ?? 'No default',
            onTap: canSet ? () => _expenseSetting(payment: true) : null,
          ),
          SettingsRow(
            icon: Icons.category_outlined,
            title: 'Default category',
            value: preferences.value.category?.label ?? 'No default',
            onTap: canSet ? () => _expenseSetting(payment: false) : null,
          ),
          SettingsRow(
            icon: Icons.grid_on_outlined,
            title: 'Heatmap thresholds',
            value:
                '${formatRupees(preferences.value.thresholds.level1Max)} / ${formatRupees(preferences.value.thresholds.level2Max)} / ${formatRupees(preferences.value.thresholds.level3Max)}',
            onTap: canSet ? _thresholds : null,
          ),
          const SettingsRow(
            icon: Icons.currency_rupee,
            title: 'Currency',
            value: 'Indian Rupee (INR)',
          ),
          if (preferences.error != null) Text(preferences.error!),
        ]),
        _section('Data & Privacy', [
          if (preview)
            const Text(
              'Cloud exports, refresh, and deletion require Google sign-in. They are unavailable in development preview.',
            ),
          SettingsRow(
            icon: Icons.file_download_outlined,
            title: 'Export expense records',
            subtitle: 'UTF-8 CSV · Choose where to save',
            onTap: canManage ? () => _export(false) : null,
          ),
          SettingsRow(
            icon: Icons.event_available_outlined,
            title: 'Export zero-spending records',
            subtitle: 'Separate CSV of confirmed dates',
            onTap: canManage ? () => _export(true) : null,
          ),
          SettingsRow(
            icon: Icons.sync,
            title: 'Refresh cloud data',
            onTap: canManage
                ? () => _perform(() async {
                    await ref.read(expenseLedgerProvider.notifier).refresh();
                    if (ref.read(expenseLedgerProvider).hasError) {
                      throw const CloudFailure(
                        'Could not refresh cloud data. Check your internet connection.',
                      );
                    }
                  }, success: 'Cloud records refreshed.')
                : null,
          ),
          SettingsRow(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy information',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacyInformation(),
              ),
            ),
          ),
          SettingsRow(
            icon: Icons.delete_sweep_outlined,
            title: 'Delete all expense data',
            destructive: true,
            onTap: canManage ? _clear : null,
          ),
          SettingsRow(
            icon: Icons.person_remove_outlined,
            title: 'Delete account',
            subtitle: 'Requires recent Google sign-in and a deployed deletion service',
            destructive: true,
            onTap: canManage ? _deleteAccount : null,
          ),
        ]),
        if (busy)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.md),
            child: LinearProgressIndicator(),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Semantics(liveRegion: true, child: Text(_message!)),
          ),
        _section('About', [
          Text('Outflow', style: Theme.of(context).textTheme.titleLarge),
          const Text('Know where it goes.'),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'A focused personal expense tracker for manual recording, spending history, and clear visual insights.',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(version),
          SettingsRow(
            icon: Icons.article_outlined,
            title: 'Open-source licenses',
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Outflow',
              applicationVersion: version,
            ),
          ),
        ]),
        if (!preview)
          _section('Sign out', [
            SettingsRow(
              icon: Icons.switch_account_outlined,
              title: 'Switch Google account',
              onTap: canManage ? () => _authAction(switching: true) : null,
            ),
            SettingsRow(
              icon: Icons.logout,
              title: 'Sign out',
              onTap: canManage ? () => _authAction(switching: false) : null,
            ),
          ]),
      ],
    );
  }
}

class _Statistic extends StatelessWidget {
  const _Statistic({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
