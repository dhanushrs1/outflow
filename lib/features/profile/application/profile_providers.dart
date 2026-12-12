import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/backend/cloud_api.dart';
import '../../../core/config/app_config.dart';
import '../../authentication/application/auth_providers.dart';
import '../../expenses/application/expense_providers.dart';
import '../data/account_repository.dart';
import '../data/export_service.dart';
import '../data/preference_store.dart';
import 'preference_providers.dart';
import '../domain/spending_overview.dart';

final spendingOverviewProvider = Provider(
  (ref) => ref.watch(expenseLedgerProvider).whenData(SpendingOverview.new),
);
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.buildNumber.isEmpty
        ? info.version
        : '${info.version} (${info.buildNumber})';
  } catch (_) {
    return 'Version unavailable';
  }
});
final profileActionsProvider = NotifierProvider<ProfileActions, bool>(
  ProfileActions.new,
);

class ProfileActions extends Notifier<bool> {
  @override
  bool build() => false;
  String _owner() {
    final user = ref.read(authViewProvider).user;
    if (ref.read(appConfigProvider).preview || user == null) {
      throw const CloudFailure(
        'Sign in to manage cloud records. Development preview has no connected account.',
      );
    }
    return user.id;
  }

  Future<T> _run<T>(Future<T> Function(String owner) action) async {
    if (state) {
      throw const CloudFailure('Another account operation is in progress.');
    }
    final owner = _owner();
    state = true;
    try {
      return await action(owner);
    } finally {
      if (ref.mounted) state = false;
    }
  }

  Future<bool> export({required bool zeroDays}) => _run(
    (owner) => ExportService(
      ref.read(expenseRepositoryProvider),
      ref.read(cloudApiProvider),
      ref.read(csvFileSaverProvider),
    ).export(owner, zeroDays: zeroDays),
  );
  Future<void> clearExpenses() =>
      _run((owner) => ref.read(expenseLedgerProvider.notifier).clearAll());
  Future<void> deleteAccount() => _run((owner) async {
    await ref.read(accountRepositoryProvider).deleteAccount(owner);
    if (!ref.mounted || ref.read(authViewProvider).user?.id != owner) return;
    try {
      await ref
          .read(preferenceStoreProvider)
          .remove(expensePreferenceKey(owner));
    } catch (_) {
      // A local preference failure must not prevent clearing the auth session.
    }
    if (!ref.mounted || ref.read(authViewProvider).user?.id != owner) return;
    await ref.read(authActionsProvider).signOut();
  });
}
