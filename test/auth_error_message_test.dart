import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:outflow/features/authentication/data/auth_error_message.dart';

void main() {
  test(
    'audience, nonce and server failures have different safe explanations',
    () {
      expect(
        authErrorMessage(
          const AuthException('Unacceptable audience: private-client'),
        ),
        contains('[google_audience]'),
      );
      expect(
        authErrorMessage(const AuthException('nonce mismatch private-token')),
        contains('[google_nonce]'),
      );
      expect(
        authErrorMessage(
          const AuthException('secret SQL details', code: 'unexpected_failure'),
        ),
        contains('profile triggers'),
      );
    },
  );
  test(
    'never exposes unknown response bodies, codes or malformed status values',
    () {
      final result = authErrorMessage(
        const AuthException(
          'secret-token',
          code: 'secret-code',
          statusCode: 'secret-status',
        ),
      );
      expect(result, contains('[auth_unknown]'));
      expect(result, isNot(contains('secret')));
      expect(
        authErrorMessage(const AuthException('secret', statusCode: '500')),
        contains('[auth_500]'),
      );
    },
  );
  test(
    'temporary network errors offer retry without blaming OAuth configuration',
    () {
      final result = authErrorMessage(
        AuthRetryableFetchException(message: 'secret'),
      );
      expect(result, contains('connection'));
      expect(result, isNot(contains('secret')));
      expect(result, isNot(contains('client ID')));
    },
  );
}
