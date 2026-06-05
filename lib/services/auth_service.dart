import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _tokenKey = 'osec_token';
  static const _nameKey = 'osec_name';
  static const _roleKey = 'osec_role';
  static const _clientKey = 'osec_client';

  Future<void> saveSession(String token, String name, String role, String client) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_nameKey, name);
    await prefs.setString(_roleKey, role);
    await prefs.setString(_clientKey, client);
  }

  Future<Map<String, String>?> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null) return null;
    return {
      'token': token,
      'name': prefs.getString(_nameKey) ?? '',
      'role': prefs.getString(_roleKey) ?? '',
      'client': prefs.getString(_clientKey) ?? '',
    };
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_clientKey);
  }

  Future<bool> isLoggedIn() async {
    final session = await getSession();
    return session != null;
  }
}
