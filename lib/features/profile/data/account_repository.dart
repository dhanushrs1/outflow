import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/cloud_api.dart';

abstract interface class AccountRepository {
  Future<void> deleteAccount(String expectedOwner);
}

class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this.client);
  final SupabaseClient client;
  @override
  Future<void> deleteAccount(String expectedOwner) async {
    if (client.auth.currentUser?.id != expectedOwner) {
      throw const CloudFailure('Your session changed. Sign in again.');
    }
    try {
      final response = await client.functions.invoke(
        'delete-account',
        body: {'confirmation': 'DELETE MY ACCOUNT'},
      );
      if (response.status != 200 ||
          response.data is! Map ||
          response.data['deleted'] != true) {
        throw const CloudFailure(
          'Account deletion was not confirmed. No success has been recorded.',
        );
      }
      if (client.auth.currentUser?.id != expectedOwner) {
        throw const CloudFailure('Your account changed during deletion.');
      }
    } on FunctionException catch (error) {
      if (error.status == 428) {
        throw const CloudFailure(
          'For your security, sign out and sign in with the same Google account, then retry deletion within five minutes.',
        );
      }
      if (error.status == 404) {
        throw const CloudFailure(
          'Account deletion is unavailable: the delete-account backend function has not been deployed.',
        );
      }
      throw const CloudFailure(
        'Account deletion could not be confirmed. Check your session, connection, and backend deployment.',
      );
    }
  }
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => SupabaseAccountRepository(ref.watch(supabaseClientProvider)),
);
