import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Wrapper around flutter_secure_storage for all sensitive data.
/// ALL auth tokens must use this — never SharedPreferences.
class SecureStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // ── Keys ─────────────────────────────────────────────────────────────────
  static const _keyAuthToken = 'auth_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUserId = 'user_id';
  static const _keyHiveEncKey = 'hive_encryption_key';

  // ── Auth Token ───────────────────────────────────────────────────────────
  static Future<void> saveAuthToken(String token) async {
    await _storage.write(key: _keyAuthToken, value: token);
  }

  static Future<String?> getAuthToken() async {
    return _storage.read(key: _keyAuthToken);
  }

  static Future<void> deleteAuthToken() async {
    await _storage.delete(key: _keyAuthToken);
  }

  // ── Refresh Token ────────────────────────────────────────────────────────
  static Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _keyRefreshToken, value: token);
  }

  static Future<String?> getRefreshToken() async {
    return _storage.read(key: _keyRefreshToken);
  }

  static Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _keyRefreshToken);
  }

  // ── User ID ──────────────────────────────────────────────────────────────
  static Future<void> saveUserId(String id) async {
    await _storage.write(key: _keyUserId, value: id);
  }

  static Future<String?> getUserId() async {
    return _storage.read(key: _keyUserId);
  }

  // ── Hive Encryption Key ──────────────────────────────────────────────────
  static Future<void> saveHiveKey(String key) async {
    await _storage.write(key: _keyHiveEncKey, value: key);
  }

  static Future<String?> getHiveKey() async {
    return _storage.read(key: _keyHiveEncKey);
  }

  // ── Clear All ────────────────────────────────────────────────────────────
  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
