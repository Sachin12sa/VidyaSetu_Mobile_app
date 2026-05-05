import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VSStorage {
  VSStorage._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyToken     = 'sanctum_token';
  static const _keySubdomain = 'school_subdomain';

  // ── Token ─────────────────────────────────────────────────────
  static Future<void> saveToken(String token) =>
      _storage.write(key: _keyToken, value: token);

  static Future<String?> getToken() =>
      _storage.read(key: _keyToken);

  static Future<void> deleteToken() =>
      _storage.delete(key: _keyToken);

  // ── Subdomain ─────────────────────────────────────────────────
  static Future<void> saveSubdomain(String subdomain) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySubdomain, subdomain);
  }

  static Future<String?> getSubdomain() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keySubdomain);
  }

  static Future<void> deleteSubdomain() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keySubdomain);
  }

  // ── Full clear on logout ──────────────────────────────────────
  static Future<void> clearAll() async {
    await _storage.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
