import 'dart:async';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'location_service.dart';

class GeofenceAlert {
  final int geofenceId;
  final String name;
  final String eventType; // 'violation' or 'exit'
  GeofenceAlert(this.geofenceId, this.name, this.eventType);
}

class GeofenceService {
  final _alertController = StreamController<GeofenceAlert>.broadcast();
  Stream<GeofenceAlert> get alerts => _alertController.stream;

  Timer? _timer;
  List<dynamic> _geofences = [];
  final Set<int> _activeViolations = {};
  final Set<int> _exitedZones = {};

  Future<void> start() async {
    try {
      _geofences = await ApiService().getGeofences();
    } catch (_) {
      _geofences = [];
    }
    await _check();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _check());
  }

  void stop() {
    _timer?.cancel();
    _alertController.close();
  }

  Future<void> _check() async {
    if (_geofences.isEmpty) return;
    final pos = await LocationService().getCurrentLocation();
    if (pos == null) return;

    for (final gf in _geofences) {
      try {
        final id = (gf['id'] as num).toInt();
        final lat = (gf['lat'] as num).toDouble();
        final lng = (gf['lng'] as num).toDouble();
        final radius = (gf['radius'] as num).toDouble();
        final type = gf['type'] as String? ?? 'restricted';
        final name = gf['name'] as String? ?? 'Geofence';

        final dist = _haversineDistance(pos.latitude, pos.longitude, lat, lng);
        final inside = dist <= radius;

        if (type == 'restricted') {
          if (inside && !_activeViolations.contains(id)) {
            _activeViolations.add(id);
            HapticFeedback.vibrate();
            await ApiService().reportGeofenceEvent(id, 'violation', pos.latitude, pos.longitude);
            _alertController.add(GeofenceAlert(id, name, 'violation'));
          } else if (!inside) {
            _activeViolations.remove(id);
          }
        } else if (type == 'permitted') {
          if (!inside && !_exitedZones.contains(id)) {
            _exitedZones.add(id);
            await ApiService().reportGeofenceEvent(id, 'exit', pos.latitude, pos.longitude);
            _alertController.add(GeofenceAlert(id, name, 'exit'));
          } else if (inside) {
            _exitedZones.remove(id);
          }
        }
      } catch (_) {
        continue;
      }
    }
  }

  double _haversineDistance(double lat1, double lng1, double lat2, double lng2) {
    const R = 6371000.0;
    final phi1 = lat1 * 3.14159265358979 / 180;
    final phi2 = lat2 * 3.14159265358979 / 180;
    final dphi = (lat2 - lat1) * 3.14159265358979 / 180;
    final dlambda = (lng2 - lng1) * 3.14159265358979 / 180;
    final a = (dphi / 2 * dphi / 2) + (phi1.abs() * phi2.abs() * (dlambda / 2 * dlambda / 2));
    final c = 2 * (a < 1 ? a : 1 - a);
    return R * c;
  }
}
