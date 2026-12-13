import 'package:supabase_flutter/supabase_flutter.dart';

/// Only predefined explanations are shown; never display raw server responses.
String authErrorMessage(AuthException error) {
  if (error is AuthRetryableFetchException) {
    return 'Could not reach the sign-in service. Check your connection and try again.';
  }
  final message = error.message.toLowerCase();
  if (message.contains('audience') ||
      message.contains('unacceptable audience')) {
    return 'Google account selected, but the app client ID is not accepted by Supabase. '
        'The Google provider must include the same Web client ID used by this app. [google_audience]';
  }
  if (message.contains('nonce')) {
    return 'Google token verification failed. Check the Google provider nonce configuration. [google_nonce]';
  }
  return switch (error.code) {
    'provider_disabled' =>
      'Google sign-in is disabled in Supabase. [provider_disabled]',
    'signup_disabled' =>
      'New account registration is disabled in Supabase. [signup_disabled]',
    'user_banned' => 'This account is currently unavailable. [user_banned]',
    'over_request_rate_limit' =>
      'Too many sign-in attempts. Wait a moment and try again.',
    'unexpected_failure' => 'The sign-in server could not complete this request. Check Supabase Auth logs, including profile triggers. [unexpected_failure]',
    'bad_jwt' => 'Google token verification failed. Check the Google provider client IDs. [bad_jwt]',
    _ =>
      'Sign-in could not finish. Please try again. '
          '[auth_${_safeStatus(error.statusCode)}]',
  };
}

String _safeStatus(String? status) =>
    status != null && RegExp(r'^\d{3}$').hasMatch(status) ? status : 'unknown';
