import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VSStorage {
  VSStorage._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyToken       = 'sanctum_token';
  static const _keySubdomain   = 'school_subdomain';
  static const _keySchoolName  = 'school_name';
  static const _keyBiometric   = 'biometric_enabled';
  static const _keyTheme       = 'theme_mode';       // 'light' | 'dark' | 'system'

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

  // ── School name ───────────────────────────────────────────────
  static Future<void> saveSchoolName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySchoolName, name);
  }

  static Future<String?> getSchoolName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keySchoolName);
  }

  // ── Biometric ─────────────────────────────────────────────────
  static Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometric, enabled);
  }

  static Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBiometric) ?? false;
  }

  // ── Theme ─────────────────────────────────────────────────────
  static Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTheme, mode);
  }

  static Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyTheme) ?? 'system';
  }

  // ── Notification preferences ──────────────────────────────────
  /// Returns map of notification pref keys → bool values.
  static Future<Map<String, bool>> getNotifPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'announcements': prefs.getBool('notif_announcements') ?? true,
      'exams':         prefs.getBool('notif_exams')         ?? true,
      'fees':          prefs.getBool('notif_fees')          ?? true,
      'leave':         prefs.getBool('notif_leave')         ?? true,
      'attendance':    prefs.getBool('notif_attendance')    ?? false,
    };
  }

  static Future<void> setNotifPref(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_$key', value);
  }

  // ── Full clear on logout ──────────────────────────────────────
  static Future<void> clearAll() async {
    await _storage.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    // Preserve user preferences on logout — no need to re-configure every login
    final biometric = prefs.getBool(_keyBiometric);
    final theme     = prefs.getString(_keyTheme);
    // Preserve notification prefs
    final notifKeys = ['announcements', 'exams', 'fees', 'leave', 'attendance'];
    final notifVals = { for (final k in notifKeys) k: prefs.getBool('notif_$k') };

    await prefs.clear();

    if (biometric != null) await prefs.setBool(_keyBiometric, biometric);
    if (theme != null)     await prefs.setString(_keyTheme, theme);
    for (final k in notifKeys) {
      if (notifVals[k] != null) await prefs.setBool('notif_$k', notifVals[k]!);
    }
  }
}
