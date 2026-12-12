import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';

final secureSessionStorageProvider = Provider<SecureSessionStorage>(
  (ref) => SecureSessionStorage(
    'outflow-session-${Uri.parse(ref.watch(appConfigProvider).supabaseUrl).host}',
  ),
);

class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage(
    this.key, {
    this._storage = const FlutterSecureStorage(),
  });
  final String key;
  final FlutterSecureStorage _storage;
  Future<void> _pending = Future<void>.value();
  Future<void> _enqueue(Future<void> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() async {
    await _pending;
    return _storage.read(key: key);
  }

  @override
  Future<void> persistSession(String persistSessionString) =>
      _enqueue(() => _storage.write(key: key, value: persistSessionString));
  @override
  Future<void> removePersistedSession() =>
      _enqueue(() => _storage.delete(key: key));
}

class SecurePkceStorage extends GotrueAsyncStorage {
  SecurePkceStorage({this._storage = const FlutterSecureStorage()});
  final FlutterSecureStorage _storage;
  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: 'outflow-pkce-$key');
  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: 'outflow-pkce-$key', value: value);
  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: 'outflow-pkce-$key');
}
