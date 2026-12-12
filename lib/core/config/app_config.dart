import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppConfig {
  const AppConfig({
    this.supabaseUrl = '',
    this.publishableKey = '',
    this.googleWebClientId = '',
    this.preview = false,
  });
  @visibleForTesting
  const AppConfig.preview() : this(preview: true);
  factory AppConfig.environment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    publishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    googleWebClientId: String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
  );
  final String supabaseUrl;
  final String publishableKey;
  final String googleWebClientId;
  final bool preview;
  String? get validationError {
    if (preview) {
      return kReleaseMode
          ? 'OUTFLOW_DEMO is disabled in release builds.'
          : null;
    }
    final url = Uri.tryParse(supabaseUrl);
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasQuery ||
        url.hasFragment) {
      return 'Set SUPABASE_URL to your HTTPS Supabase project URL.';
    }
    if (!publishableKey.startsWith('sb_publishable_') ||
        publishableKey.contains('YOUR_')) {
      return 'Set SUPABASE_PUBLISHABLE_KEY to a publishable key, never a secret or service role key.';
    }
    if (!googleWebClientId.endsWith('.apps.googleusercontent.com') ||
        googleWebClientId.contains('YOUR_')) {
      return 'Set GOOGLE_WEB_CLIENT_ID to your Web OAuth client ID.';
    }
    return null;
  }
}

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.environment());
