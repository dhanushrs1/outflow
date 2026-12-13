class UserIdentity {
  const UserIdentity({
    required this.id,
    this.email,
    this.displayName,
    this.avatarUrl,
    this.createdAt,
    this.provider,
  });
  final String id;
  final String? email;
  final String? displayName;
  final String? avatarUrl;
  final DateTime? createdAt;
  final String? provider;
  String get initials => name
      .split(RegExp(r'\s+'))
      .take(2)
      .map((part) => part.substring(0, 1))
      .join()
      .toUpperCase();
  String get name => displayName?.trim().isNotEmpty == true
      ? displayName!.trim()
      : 'Your account';
  String? get safeAvatar =>
      Uri.tryParse(avatarUrl ?? '')?.scheme == 'https' ? avatarUrl : null;
}

abstract interface class AuthGateway {
  Stream<UserIdentity?> get changes;
  Future<UserIdentity?> restore();
  Future<UserIdentity?> signIn();
  Future<void> signOut();
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A temporary refresh interruption; never a revoked or signed-out session.
class SessionRefreshUnavailable implements Exception {
  const SessionRefreshUnavailable();
}
