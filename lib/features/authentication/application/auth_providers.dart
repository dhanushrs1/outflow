import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/cloud_api.dart';
import '../../../core/config/app_config.dart';
import '../data/supabase_auth_gateway.dart';
import '../data/secure_session_storage.dart';
import '../domain/auth_gateway.dart';

export '../domain/auth_gateway.dart';

final authGatewayProvider = Provider<AuthGateway>(
  (ref) => SupabaseAuthGateway(
    ref.watch(supabaseClientProvider),
    ref.watch(appConfigProvider).googleWebClientId,
    ref.watch(secureSessionStorageProvider),
  ),
);

enum SessionPhase { restoring, signedOut, authenticated }

class AuthView {
  const AuthView({
    this.phase = SessionPhase.restoring,
    this.user,
    this.busy = false,
    this.message,
  });
  final SessionPhase phase;
  final UserIdentity? user;
  final bool busy;
  final String? message;
  String get realm =>
      phase == SessionPhase.authenticated ? user!.id : phase.name;
}

final authSessionProvider = NotifierProvider<AuthSessionController, AuthView>(
  AuthSessionController.new,
);

class AuthSessionController extends Notifier<AuthView> {
  int _generation = 0;
  bool _operating = false;
  @override
  AuthView build() {
    final gateway = ref.watch(authGatewayProvider);
    var alive = true;
    final version = ++_generation;
    final subscription = gateway.changes.listen(
      (user) {
        if (!alive || _operating) return;
        _generation++;
        state = AuthView(
          phase: user == null
              ? SessionPhase.signedOut
              : SessionPhase.authenticated,
          user: user,
        );
      },
      onError: (Object error, StackTrace stack) {
        if (error is SessionRefreshUnavailable) return;
        if (alive && !_operating) {
          _generation++;
          state = const AuthView(
            phase: SessionPhase.signedOut,
            message: 'Your session could not be refreshed. Connect to the internet and sign in again.',
          );
        }
      },
    );
    ref.onDispose(() {
      alive = false;
      subscription.cancel();
    });
    Future<void>(() async {
      try {
        final user = await gateway.restore();
        if (alive && version == _generation) {
          state = AuthView(
            phase: user == null
                ? SessionPhase.signedOut
                : SessionPhase.authenticated,
            user: user,
          );
        }
      } catch (_) {
        if (alive && version == _generation) {
          state = const AuthView(
            phase: SessionPhase.signedOut,
            message: 'Could not restore your session. Check your internet connection and sign in again.',
          );
        }
      }
    });
    return const AuthView();
  }

  Future<void> signIn() async {
    if (_operating) return;
    _operating = true;
    ++_generation;
    state = const AuthView(phase: SessionPhase.signedOut, busy: true);
    try {
      final user = await ref.read(authGatewayProvider).signIn();
      if (!ref.mounted) return;
      state = AuthView(
        phase: user == null
            ? SessionPhase.signedOut
            : SessionPhase.authenticated,
        user: user,
        message: user == null
            ? 'Google sign-in did not complete. If you selected an account, check the Android OAuth package name and signing SHA-1 in Google Cloud, then try again.'
            : null,
      );
    } catch (error) {
      if (ref.mounted) {
        state = AuthView(
          phase: SessionPhase.signedOut,
          message: error is AuthFailure ? error.message : 'Could not connect. Check your internet connection and try again.',
        );
      }
    } finally {
      _operating = false;
    }
  }

  Future<void> signOut() async {
    if (_operating) return;
    _operating = true;
    // Hide and dispose the previous account's entire application state immediately.
    _generation++;
    state = const AuthView(phase: SessionPhase.signedOut, busy: true);
    try {
      await ref.read(authGatewayProvider).signOut();
    } catch (error) {
      if (ref.mounted) {
        state = AuthView(
          phase: SessionPhase.signedOut,
          message: error is AuthFailure ? error.message : 'Signed out on this device. Server revocation may need an internet connection.',
        );
      }
      return;
    } finally {
      _operating = false;
    }
    if (ref.mounted) state = const AuthView(phase: SessionPhase.signedOut);
  }

  Future<void> switchAccount() async {
    if (_operating) return;
    await signOut();
    if (ref.mounted && state.message == null) await signIn();
  }
}

// Read-only snapshots/actions injected into a new, independent account container.
final authViewProvider = Provider<AuthView>(
  (ref) => const AuthView(phase: SessionPhase.signedOut),
);
final authActionsProvider = Provider<AuthSessionController>(
  (ref) => ref.read(authSessionProvider.notifier),
);
