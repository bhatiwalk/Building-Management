import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tenant_user.dart';

/// Keeps the token, the user and the chosen language on the phone.
class SessionStore {
  static const String _tokenKey = 'sadguru.token';
  static const String _userKey = 'sadguru.user';
  static const String _langKey = 'sadguru.lang';
  static const String _emailKey = 'sadguru.rememberEmail';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String?> readToken() async => (await _prefs).getString(_tokenKey);

  Future<TenantUser?> readUser() async {
    final raw = (await _prefs).getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return TenantUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(String token, TenantUser user) async {
    final prefs = await _prefs;
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  Future<String> readLanguage() async => (await _prefs).getString(_langKey) ?? 'en';

  Future<void> saveLanguage(String language) async =>
      (await _prefs).setString(_langKey, language);

  Future<String?> readRememberedEmail() async => (await _prefs).getString(_emailKey);

  Future<void> saveRememberedEmail(String? email) async {
    final prefs = await _prefs;
    if (email == null || email.isEmpty) {
      await prefs.remove(_emailKey);
    } else {
      await prefs.setString(_emailKey, email);
    }
  }
}
