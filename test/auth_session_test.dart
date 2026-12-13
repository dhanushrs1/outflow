import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:outflow/app/router/app_router.dart';
import 'package:outflow/core/config/app_config.dart';
import 'package:outflow/features/authentication/application/auth_providers.dart';

class FakeAuth implements AuthGateway {
  final events = StreamController<UserIdentity?>.broadcast(sync: true);
  final restoration = Completer<UserIdentity?>();
  UserIdentity? nextUser;
  Object? signInFailure;
  Completer<UserIdentity?>? pendingSignIn;
  int signInCalls = 0;
  int signOutCalls = 0;
  @override
  Stream<UserIdentity?> get changes => events.stream;
  @override
  Future<UserIdentity?> restore() => restoration.future;
  @override
  Future<UserIdentity?> signIn() async {
    signInCalls++;
    if (signInFailure != null) throw signInFailure!;
    return pendingSignIn == null ? nextUser : pendingSignIn!.future;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    events.add(null);
  }
}

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  const alice = UserIdentity(id: 'alice', displayName: 'Alice');
  const bob = UserIdentity(id: 'bob', displayName: 'Bob');
  late FakeAuth gateway;
  late ProviderContainer container;
  setUp(() {
    gateway = FakeAuth();
    container = ProviderContainer(
      overrides: [authGatewayProvider.overrideWithValue(gateway)],
    );
    container.listen(authSessionProvider, (_, _) {});
  });
  tearDown(() async {
    container.dispose();
    await gateway.events.close();
  });

  test('restoration stays on splash; every financial route is protected for guests', () async {
    expect(container.read(authSessionProvider).phase, SessionPhase.restoring);
    for (final path in [
      '/',
      '/history',
      '/add-expense',
      '/analytics',
      '/profile',
      '/expense/id/edit',
      '/unknown',
    ]) {
      expect(
        authRedirect(container.read(authSessionProvider), path),
        '/splash',
      );
      expect(
        authRedirect(const AuthView(phase: SessionPhase.signedOut), path),
        '/sign-in',
      );
    }
    gateway.restoration.complete(alice);
    await flush();
    final restored = container.read(authSessionProvider);
    expect(restored.user?.id, 'alice');
    expect(authRedirect(restored, '/sign-in'), '/');
    expect(authRedirect(restored, '/history'), isNull);
  });

  test(
    'temporary refresh interruption retains identity; sign-out still clears it',
    () async {
      gateway.restoration.complete(alice);
      await flush();
      gateway.events.addError(
        const SessionRefreshUnavailable(),
        StackTrace.current,
      );
      await flush();
      expect(container.read(authSessionProvider).user?.id, 'alice');
      expect(gateway.signInCalls, 0);
      expect(gateway.signOutCalls, 0);
      gateway.events.add(null);
      expect(container.read(authSessionProvider).user, isNull);
      expect(container.read(authSessionProvider).phase, SessionPhase.signedOut);
    },
  );

  test('new auth events supersede a stale restoration response', () async {
    gateway.events.add(bob);
    gateway.restoration.complete(alice);
    await flush();
    expect(container.read(authSessionProvider).user?.id, 'bob');
    gateway.events.add(null);
    expect(container.read(authSessionProvider).phase, SessionPhase.signedOut);
  });

  test(
    'cancel, failure, duplicate taps, sign-in, switching, and sign-out',
    () async {
      gateway.restoration.complete(null);
      await flush();
      final controller = container.read(authSessionProvider.notifier);
      await controller.signIn();
      expect(
        container.read(authSessionProvider).message,
        contains('Google sign-in did not complete'),
      );
      expect(container.read(authSessionProvider).user, isNull);
      gateway.signInFailure = const AuthFailure('Check Google configuration.');
      await controller.signIn();
      expect(
        container.read(authSessionProvider).message,
        'Check Google configuration.',
      );
      gateway.signInFailure = null;
      gateway.pendingSignIn = Completer<UserIdentity?>();
      final operation = controller.signIn();
      final calls = gateway.signInCalls;
      await controller.signIn();
      expect(gateway.signInCalls, calls);
      expect(container.read(authSessionProvider).busy, isTrue);
      gateway.pendingSignIn!.complete(alice);
      await operation;
      expect(container.read(authSessionProvider).user?.id, 'alice');
      gateway.pendingSignIn = null;
      gateway.nextUser = bob;
      await controller.switchAccount();
      expect(gateway.signOutCalls, 1);
      expect(container.read(authSessionProvider).user?.id, 'bob');
      final signOut = controller.signOut();
      expect(container.read(authSessionProvider).user, isNull);
      await signOut;
      expect(container.read(authSessionProvider).phase, SessionPhase.signedOut);
    },
  );

  test(
    'stream failures clear authenticated identity without exposing raw errors',
    () async {
      gateway.restoration.complete(alice);
      await flush();
      gateway.events.addError(
        Exception('sensitive server details'),
        StackTrace.current,
      );
      expect(container.read(authSessionProvider).user, isNull);
      expect(
        container.read(authSessionProvider).message,
        isNot(contains('sensitive')),
      );
    },
  );

  test(
    'configuration defaults to cloud and rejects privileged key formats',
    () {
      expect(const AppConfig().preview, isFalse);
      expect(const AppConfig().validationError, contains('SUPABASE_URL'));
      for (final key in [
        'sb_secret_do-not-use',
        'eyJhbGciOiJIUzI1NiJ9.service_role',
      ]) {
        expect(
          AppConfig(
            supabaseUrl: 'https://example.supabase.co',
            publishableKey: key,
            googleWebClientId: 'example.apps.googleusercontent.com',
          ).validationError,
          contains('PUBLISHABLE'),
        );
      }
      expect(const AppConfig.preview().validationError, isNull);
    },
  );
}
