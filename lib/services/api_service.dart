import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'location_service.dart';
import 'offline_store.dart';

class ApiService {
  static const baseUrl = 'https://control.osecurityltd.com';
  final AuthService authService = AuthService();

  Future<Map<String, String>> _authHeaders() async {
    final session = await authService.getSession();
    final token = session?['token'] ?? '';
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['token'] != null) {
        await authService.saveSession(
          data['token'],
          data['user']['name'] ?? '',
          data['user']['role'] ?? '',
          data['user']['client'] ?? '',
        );
      }
      return data;
    }
    return null;
  }

  Future<bool> submitCheckpoint(String checkpoint, String status, String notes) async {
    final session = await authService.getSession();
    final officer = session?['name'] ?? 'Unknown';
    final location = await LocationService().getCurrentLocation();
    final data = {
      'checkpoint': checkpoint,
      'status': status,
      'notes': notes,
      'officer': officer,
      'latitude': location?.latitude,
      'longitude': location?.longitude,
    };
    try {
      final headers = await _authHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/patrol'),
        headers: headers,
        body: jsonEncode(data),
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) return true;
      throw Exception('API error ${response.statusCode}');
    } catch (_) {
      await OfflineStore().queueEvent('checkpoint', data);
      return true;
    }
  }

  Future<Map<String, dynamic>?> submitIncident(
    String title,
    String location,
    String level,
    String notes, {
    String? photoUrl,
  }) async {
    final session = await authService.getSession();
    final officer = session?['name'] ?? 'Unknown';
    final gps = await LocationService().getCurrentLocation();
    final data = {
      'title': title,
      'location': location,
      'level': level,
      'notes': notes,
      'officer': officer,
      'latitude': gps?.latitude,
      'longitude': gps?.longitude,
      'photo_url': photoUrl,
    };
    try {
      final headers = await _authHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/incidents'),
        headers: headers,
        body: jsonEncode(data),
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) return jsonDecode(response.body);
      throw Exception('API error ${response.statusCode}');
    } catch (_) {
      await OfflineStore().queueEvent('incident', data);
      return {'offline': true, 'ref': 'OFFLINE_${DateTime.now().millisecondsSinceEpoch}'};
    }
  }

  Future<List<dynamic>> getPatrolLog() async {
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/api/patrol'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<List<dynamic>> getRoutes(String officerName) async {
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/api/routes?officer=${Uri.encodeComponent(officerName)}'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<List<dynamic>> getRouteCheckpoints(int routeId) async {
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/api/routes/$routeId/checkpoints'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<bool> completeCheckpoint(
    int routeId,
    int checkpointId,
    String status,
    String notes, {
    bool nfcScanned = false,
    String? photoUrl,
  }) async {
    final headers = await _authHeaders();
    final location = await LocationService().getCurrentLocation();
    final response = await http.post(
      Uri.parse('$baseUrl/api/routes/complete'),
      headers: headers,
      body: jsonEncode({
        'route_id': routeId,
        'checkpoint_id': checkpointId,
        'status': status,
        'notes': notes,
        'nfc_scanned': nfcScanned,
        'officer': (await authService.getSession())?['name'] ?? 'Unknown',
        'latitude': location?.latitude,
        'longitude': location?.longitude,
        'photo_url': photoUrl,
      }),
    );
    return response.statusCode == 200;
  }

  Future<List<dynamic>> getMessages({String channel = 'group', String? withOfficer}) async {
    final headers = await _authHeaders();
    final query = withOfficer != null
        ? 'channel=$channel&with=${Uri.encodeComponent(withOfficer)}'
        : 'channel=$channel';
    final response = await http.get(
      Uri.parse('$baseUrl/api/messages?$query'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<bool> sendPanicAlert(String officer) async {
    final headers = await _authHeaders();
    final location = await LocationService().getCurrentLocation();
    final response = await http.post(
      Uri.parse('$baseUrl/api/panic'),
      headers: headers,
      body: jsonEncode({
        'officer': officer,
        'latitude': location?.latitude,
        'longitude': location?.longitude,
      }),
    );
    return response.statusCode == 200;
  }

  Future<String?> uploadPhoto(String filePath) async {
    final session = await authService.getSession();
    final token = session?['token'] ?? '';
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/upload'));
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('photo', filePath));
    final response = await request.send();
    if (response.statusCode == 200) {
      final body = await response.stream.bytesToString();
      return jsonDecode(body)['url'] as String?;
    }
    return null;
  }

  Future<List<dynamic>> getPostOrders({String? category}) async {
    final headers = await _authHeaders();
    final query = category != null ? '?category=${Uri.encodeComponent(category)}' : '';
    final response = await http.get(
      Uri.parse('$baseUrl/api/post-orders$query'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<List<dynamic>> getGeofences() async {
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/api/geofence'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<bool> reportGeofenceEvent(int geofenceId, String eventType, double? lat, double? lng) async {
    final headers = await _authHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/api/geofence'),
      headers: headers,
      body: jsonEncode({
        'geofence_id': geofenceId,
        'event_type': eventType,
        'latitude': lat,
        'longitude': lng,
        'officer': (await authService.getSession())?['name'] ?? 'Unknown',
      }),
    );
    return response.statusCode == 200;
  }

  Future<Map<String, dynamic>> syncOfflineQueue() async {
    return OfflineStore().syncPending();
  }

  Future<String?> generateAiReport({
    required String title,
    required String location,
    required String level,
    required String officer,
    required String notes,
  }) async {
    try {
      final headers = await _authHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/ai/report'),
        headers: headers,
        body: jsonEncode({
          'title': title,
          'location': location,
          'level': level,
          'officer': officer,
          'notes': notes,
          'time': DateTime.now().toLocal().toString(),
        }),
      ).timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['report'] as String?;
      }
    } catch (_) {}
    return null;
  }

  Future<void> logout() async {
    await authService.clearSession();
  }
}
