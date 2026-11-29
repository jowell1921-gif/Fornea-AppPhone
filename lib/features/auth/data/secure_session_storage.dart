import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Guarda la sesión de Supabase **cifrada** (Keystore en Android, Keychain en iOS).
///
/// Por defecto `supabase_flutter` la guarda en `SharedPreferences`, que no está cifrado; la
/// sesión incluye el *refresh token*, que permite entrar en la cuenta, así que se sustituye.
class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage(this._storage);

  static const String _key = 'fornea-supabase-session';

  final FlutterSecureStorage _storage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: _key);

  @override
  Future<String?> accessToken() => _storage.read(key: _key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _key, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _key);
}

/// Almacén del código temporal del acceso seguro (PKCE) que usan Google y los enlaces de los
/// correos. Dura segundos, pero también va cifrado.
class SecurePkceStorage extends GotrueAsyncStorage {
  const SecurePkceStorage(this._storage);

  static const String _prefix = 'fornea-pkce-';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: '$_prefix$key');

  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: '$_prefix$key', value: value);

  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: '$_prefix$key');
}
