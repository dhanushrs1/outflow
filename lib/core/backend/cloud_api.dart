import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw StateError('Supabase has not been initialized.'),
);

abstract interface class CloudApi {
  String? get userId;
  Future<dynamic> call(String function, Map<String, dynamic> parameters);
}

class SupabaseCloudApi implements CloudApi {
  SupabaseCloudApi(this.client);
  final SupabaseClient client;
  @override
  String? get userId {
    final session = client.auth.currentSession;
    return session == null || session.isExpired ? null : session.user.id;
  }

  @override
  Future<dynamic> call(String function, Map<String, dynamic> parameters) =>
      client.rpc(function, params: parameters);
}

final cloudApiProvider = Provider<CloudApi>(
  (ref) => SupabaseCloudApi(ref.watch(supabaseClientProvider)),
);

class CloudFailure implements Exception {
  const CloudFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

String cloudErrorMessage(Object error) {
  if (error is CloudFailure) return error.message;
  if (error is AuthException ||
      (error is PostgrestException && error.code == '42501')) {
    return 'Your session is unavailable. Please sign in again.';
  }
  if (error is PostgrestException && error.code == '23514') {
    return 'This date or expense conflicts with its current records. Refresh and check the entry.';
  }
  return 'Could not reach the cloud. Check your internet connection and try again. No offline changes are queued.';
}
