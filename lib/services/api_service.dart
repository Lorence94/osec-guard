import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ApiService {
  static const String baseUrl = 'https://control.osecurityltd.com';

  static Future<Map<String, String>> _authHeaders() async {
    final session = await AuthService.getSession();
    final cookie = session['cookie'] ?? '';
    return {
      'Content-Type': 'application/json',
      if (cookie.isNotEmpty) 'Cookie': cookie,
    };
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final setCookie = res.headers['set-cookie'] ?? '';
      final cookieValue = setCookie.split(';').first;
      return {'success': true, 'data': data, 'cookie': cookieValue};
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return {'success': false, 'error': body['error'] ?? 'Login failed'};
  }

  static Future<bool> logout() async {
    try {
      final headers = await _authHeaders();
      await http.post(Uri.parse('$baseUrl/api/auth/logout'), headers: headers);
    } catch (_) {}
    await AuthService.clearSession();
    return true;
  }

  static Future<Map<String, dynamic>> submitCheckpoint({
    required String officer,
    required String checkpoint,
    required String status,
    String notes = '',
    String site = 'Paddington Square',
  }) async {
    final headers = await _authHeaders();
    final res = await http.post(
      Uri.parse('$baseUrl/api/patrol'),
      headers: headers,
      body: jsonEncode({
        'officer': officer,
        'checkpoint': checkpoint,
        'status': status,
        'notes': notes,
        'site': site,
      }),
    );
    if (res.statusCode == 401) {
      await AuthService.clearSession();
      return {'success': false, 'error': 'Session expired', 'unauthorized': true};
    }
    if (res.statusCode == 200) return {'success': true};
    return {'success': false, 'error': 'Failed to submit checkpoint'};
  }

  static Future<Map<String, dynamic>> submitIncident({
    required String title,
    required String location,
    required String level,
    required String officer,
    String notes = '',
  }) async {
    final headers = await _authHeaders();
    final res = await http.post(
      Uri.parse('$baseUrl/api/incidents'),
      headers: headers,
      body: jsonEncode({
        'title': title,
        'location': location,
        'level': level,
        'officer': officer,
        'notes': notes,
      }),
    );
    if (res.statusCode == 401) {
      await AuthService.clearSession();
      return {'success': false, 'error': 'Session expired', 'unauthorized': true};
    }
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return {'success': true, 'ref': data['ref']};
    }
    return {'success': false, 'error': 'Failed to submit incident'};
  }

  static Future<List<dynamic>> getPatrolLog() async {
    final headers = await _authHeaders();
    final res = await http.get(Uri.parse('$baseUrl/api/patrol'), headers: headers);
    if (res.statusCode == 401) {
      await AuthService.clearSession();
      return [];
    }
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }
}
