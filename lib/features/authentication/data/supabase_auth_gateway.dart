import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide UserIdentity;

import '../domain/auth_gateway.dart';
import 'auth_error_message.dart';

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this.client, this.webClientId, this.sessionStorage);
  final SupabaseClient client;
  final String webClientId;
  final LocalStorage sessionStorage;
  Future<void>? _googleReady;
  Future<void> _initializeGoogle() => _googleReady ??= GoogleSignIn.instance
      .initialize(serverClientId: webClientId);
  UserIdentity _identity(User user) => UserIdentity(
    id: user.id,
    email: user.email,
    displayName:
        (user.userMetadata?['full_name'] ?? user.userMetadata?['name'])
            as String?,
    avatarUrl: user.userMetadata?['avatar_url'] as String?,
    createdAt: DateTime.tryParse(user.createdAt),
    provider: user.appMetadata['provider'] as String?,
  );
  @override
  Stream<UserIdentity?> get changes => client.auth.onAuthStateChange
      .map((event) {
        final session = event.session;
        return session == null ? null : _identity(session.user);
      })
      .handleError((Object error) {
        if (error is AuthRetryableFetchException) {
          throw const SessionRefreshUnavailable();
        }
        throw error;
      });
  @override
  Future<UserIdentity?> restore() async {
    final session = client.auth.currentSession;
    if (session == null) return null;
    if (!session.isExpired) return _identity(session.user);
    try {
      final response = await client.auth.refreshSession();
      return response.user == null ? null : _identity(response.user!);
    } on AuthRetryableFetchException {
      // Keep the refresh token; the SDK retries when connectivity returns.
      // This identity grants no access: every cloud request still requires auth/RLS.
      return _identity(session.user);
    } on AuthException {
      // The SDK removes sessions rejected by the server. Do not erase credentials
      // ourselves for an unknown service error.
      if (client.auth.currentSession == null) return null;
      rethrow;
    }
  }

  @override
  Future<UserIdentity?> signIn() async {
    try {
      await _initializeGoogle();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthFailure(
          'Native Google Sign-In is not supported on this platform. Use the Android app.',
        );
      }
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const AuthFailure(
          'Google did not return an ID token. Check the Web OAuth client ID and Android signing certificate.',
        );
      }
      final response = await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: token,
      );
      if (response.user == null) {
        throw const AuthFailure('Sign-in did not complete. Please try again.');
      }
      return _identity(response.user!);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw const AuthFailure(
          'Google rejected this app configuration. Check com.dhanush.outflow, this APK signing SHA-1, and the Web OAuth client ID in Google Cloud.',
        );
      }
      throw const AuthFailure(
        'Google Sign-In could not complete. Check your connection and OAuth client configuration.',
      );
    } on AuthException catch (error) {
      throw AuthFailure(authErrorMessage(error));
    }
  }

  @override
  Future<void> signOut() async {
    // Supabase clears its local session before requesting server-side revocation.
    try {
      await client.auth.signOut(scope: SignOutScope.local);
    } finally {
      try {
        await sessionStorage.removePersistedSession();
      } catch (_) {
        throw const AuthFailure(
          'The saved session could not be removed. Check device secure storage before using another account.',
        );
      }
      if (_googleReady != null) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
    }
  }
}
