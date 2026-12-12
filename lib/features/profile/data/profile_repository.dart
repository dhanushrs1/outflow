import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/cloud_api.dart';
import '../../../core/config/app_config.dart';
import '../../authentication/application/auth_providers.dart';

abstract interface class ProfileRepository {
  Future<UserIdentity> fetch(UserIdentity identity);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this.api);
  final CloudApi api;
  @override
  Future<UserIdentity> fetch(UserIdentity identity) async {
    if (api.userId != identity.id) {
      throw const CloudFailure('Your session changed.');
    }
    final result = await api.call('outflow_profile', {
      'p_display_name': identity.displayName,
      'p_avatar_url': identity.safeAvatar,
    });
    if (api.userId != identity.id) {
      throw const CloudFailure('Your session changed.');
    }
    final row = Map<String, dynamic>.from(result as Map);
    if (row['id'] != identity.id) {
      throw const CloudFailure('Profile ownership mismatch.');
    }
    return UserIdentity(
      id: identity.id,
      email: identity.email,
      displayName: row['display_name'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      createdAt: identity.createdAt,
      provider: identity.provider,
    );
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(cloudApiProvider)),
);
final userProfileProvider = FutureProvider<UserIdentity?>((ref) {
  final identity = ref.watch(authViewProvider).user;
  if (ref.watch(appConfigProvider).preview || identity == null) return identity;
  return ref.watch(profileRepositoryProvider).fetch(identity);
});
