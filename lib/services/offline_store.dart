import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class OfflineStore {
  static const _queueKey = 'offline_queue';
  final AuthService _auth = AuthService();

  Future<void> queueEvent(String type, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = prefs.getStringList(_queueKey) ?? [];
    final event = {
      'type': type,
      'data': data,
      'offline_id': '${type}_${DateTime.now().millisecondsSinceEpoch}',
      'timestamp': DateTime.now().toIso8601String(),
    };
    queue.add(jsonEncode(event));
    await prefs.setStringList(_queueKey, queue);
  }

  Future<int> getPendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_queueKey) ?? []).length;
  }

  Future<Map<String, dynamic>> syncPending() async {
    final prefs = await SharedPreferences.getInstance();
    final queue = prefs.getStringList(_queueKey) ?? [];
    if (queue.isEmpty) return {'synced': 0, 'failed': 0};
    final session = await _auth.getSession();
    final token = session?['token'] ?? '';
    final events = queue.map((e) => jsonDecode(e)).toList();
    try {
      final response = await http.post(
        Uri.parse('https://control.osecurityltd.com/api/sync'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({'events': events}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        await prefs.setStringList(_queueKey, []);
        return result;
      }
    } catch (e) {
      // ignore — will retry next time
    }
    return {'synced': 0, 'failed': queue.length};
  }
}
