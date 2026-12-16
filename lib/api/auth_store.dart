import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the JWT. MVP uses shared_preferences; move to flutter_secure_storage before release.
class AuthStore {
  static const _key = 'auth_token';

  static String? token;
  static final ValueNotifier<bool> loggedIn = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_key);
    loggedIn.value = token != null;
  }

  static Future<void> save(String newToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, newToken);
    token = newToken;
    loggedIn.value = true;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    token = null;
    loggedIn.value = false;
  }
}
