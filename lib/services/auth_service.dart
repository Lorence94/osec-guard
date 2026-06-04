import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _keySession = 'osec_session';
  static const _keyUserName = 'osec_user_name';
  static const _keyRole = 'osec_role';
  static const _keyClientName = 'osec_client_name';
  static const _keyCookie = 'osec_cookie';

  static Future<void> saveSession({
    required String cookie,
    required String userName,
    required String role,
    required String clientName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySession, true);
    await prefs.setString(_keyCookie, cookie);
    await prefs.setString(_keyUserName, userName);
    await prefs.setString(_keyRole, role);
    await prefs.setString(_keyClientName, clientName);
  }

  static Future<Map<String, String?>> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'cookie': prefs.getString(_keyCookie),
      'userName': prefs.getString(_keyUserName),
      'role': prefs.getString(_keyRole),
      'clientName': prefs.getString(_keyClientName),
    };
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keySession) ?? false;
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
