import 'dart:async';

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/backend/cloud_api.dart';
import '../features/profile/data/account_repository.dart';
import '../features/profile/data/export_service.dart';
import '../features/profile/data/preference_store.dart';
import '../features/profile/application/preference_providers.dart';
import '../core/theme/app_theme.dart';
import '../features/authentication/application/auth_providers.dart';
import '../features/expenses/application/expense_providers.dart';
import '../features/profile/data/profile_repository.dart';
import 'router/app_router.dart';

class OutflowApp extends ConsumerStatefulWidget {
  const OutflowApp({super.key});
  @override
  ConsumerState<OutflowApp> createState() => _OutflowAppState();
}

class _OutflowAppState extends ConsumerState<OutflowApp> {
  ProviderContainer? _account;
  String? _realm;
  @override
  void dispose() {
    _account?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final appearance = ref.watch(appearanceControllerProvider);
    final view = config.preview
        ? const AuthView(
            phase: SessionPhase.authenticated,
            user: UserIdentity(id: 'preview', displayName: 'Alex'),
          )
        : ref.watch(authSessionProvider);
    final commands = config.preview
        ? null
        : ref.read(authSessionProvider.notifier);
    final repository = view.user == null
        ? null
        : ref.read(expenseRepositoryProvider);
    final profile = view.user == null || config.preview
        ? null
        : ref.watch(profileRepositoryProvider);
    final overrides = [
      appConfigProvider.overrideWithValue(config),
      preferenceStoreProvider.overrideWithValue(
        ref.read(preferenceStoreProvider),
      ),
      appearanceViewProvider.overrideWithValue(appearance),
      appearanceActionsProvider.overrideWithValue(
        ref.read(appearanceControllerProvider.notifier),
      ),
      csvFileSaverProvider.overrideWithValue(ref.read(csvFileSaverProvider)),
      if (view.user != null && !config.preview) ...[
        cloudApiProvider.overrideWith(
          (accountRef) => ref.read(cloudApiProvider),
        ),
        accountRepositoryProvider.overrideWith(
          (accountRef) => ref.read(accountRepositoryProvider),
        ),
      ],
      authViewProvider.overrideWithValue(view),
      if (commands != null) authActionsProvider.overrideWithValue(commands),
      if (repository != null)
        expenseRepositoryProvider.overrideWithValue(repository),
      if (profile != null) profileRepositoryProvider.overrideWithValue(profile),
      // Preserve a deterministic test clock, while letting the normal clock advance.
      appNowProvider.overrideWith((accountRef) {
        final timer = Timer(
          const Duration(minutes: 1),
          accountRef.invalidateSelf,
        );
        accountRef.onDispose(timer.cancel);
        ref.invalidate(appNowProvider);
        return ref.read(appNowProvider);
      }),
    ];
    if (_realm != view.realm) {
      final previous = _account;
      _realm = view.realm;
      _account = ProviderContainer(overrides: overrides);
      if (previous != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
      }
    } else {
      _account!.updateOverrides(overrides);
    }
    return UncontrolledProviderScope(
      key: ValueKey(_realm),
      container: _account!,
      child: const _SessionApp(),
    );
  }
}

class _SessionApp extends ConsumerStatefulWidget {
  const _SessionApp();
  @override
  ConsumerState<_SessionApp> createState() => _SessionAppState();
}

class _SessionAppState extends ConsumerState<_SessionApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(authViewProvider).user != null) {
      ref.invalidate(appNowProvider);
      ref.read(expenseLedgerProvider.notifier).refresh();
      ref.invalidate(userProfileProvider);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    builder: (context, child) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: dark
              ? Brightness.light
              : Brightness.dark,
        ),
        child: child!,
      );
    },
    title: 'Outflow',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: switch (ref.watch(appearanceViewProvider).value) {
      AppAppearance.system => ThemeMode.system,
      AppAppearance.light => ThemeMode.light,
      AppAppearance.dark => ThemeMode.dark,
    },
    routerConfig: ref.watch(appRouterProvider),
  );
}
