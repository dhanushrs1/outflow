import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/backend/cloud_api.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/foundation_components.dart';
import '../features/authentication/data/secure_session_storage.dart';
import 'app.dart';

class OutflowBootstrap extends ConsumerStatefulWidget {
  const OutflowBootstrap({super.key});
  @override
  ConsumerState<OutflowBootstrap> createState() => _OutflowBootstrapState();
}

class _OutflowBootstrapState extends ConsumerState<OutflowBootstrap> {
  Future<SupabaseClient>? _initialization;
  ProviderContainer? _runtime;
  @override
  void dispose() {
    _runtime?.dispose();
    super.dispose();
  }

  Future<SupabaseClient> _initialize(AppConfig config) async {
    final instance = await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.publishableKey,
      debug: false,
      authOptions: FlutterAuthClientOptions(
        localStorage: ref.read(secureSessionStorageProvider),
        pkceAsyncStorage: SecurePkceStorage(),
        detectSessionInUri: false,
        autoRefreshToken: true,
      ),
    );
    return instance.client;
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    if (config.validationError != null) {
      return _StartupFrame(
        child: ScreenContainer(
          title: 'Configuration required',
          description: 'Outflow could not start.',
          children: [
            Text(config.validationError!),
            const Text(
              'See docs/BACKEND_SETUP.md and launch with --dart-define-from-file=config/local.json.',
            ),
          ],
        ),
      );
    }
    _initialization ??= _initialize(config);
    return FutureBuilder<SupabaseClient>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupFrame(
            child: ErrorState(
              message: 'Outflow could not initialize secure session storage or Supabase. Check configuration and device storage, then retry.',
              onRetry: () => setState(() => _initialization = null),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const _StartupFrame(
            child: LoadingState(message: 'Starting Outflow…'),
          );
        }
        _runtime ??= ProviderContainer(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            supabaseClientProvider.overrideWithValue(snapshot.requireData),
            secureSessionStorageProvider.overrideWithValue(
              ref.read(secureSessionStorageProvider),
            ),
          ],
        );
        return UncontrolledProviderScope(
          container: _runtime!,
          child: const OutflowApp(),
        );
      },
    );
  }
}

class _StartupFrame extends StatelessWidget {
  const _StartupFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Outflow',
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: Scaffold(
      body: SafeArea(child: Center(child: child)),
    ),
  );
}
