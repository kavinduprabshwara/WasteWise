import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../models/collection.dart';
import 'road_routes.dart';

class RoutePreview extends ChangeNotifier {
  RoutePreview(this.service);
  final RoadRouteService service;
  RoadRoute? route;
  String? message;
  bool loading = false;
  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;
  String? _key;
  LatLng? _origin;
  DateTime? _attempt;

  void update(LatLng? origin, List<LatLng?> stops, {bool force = false}) {
    final unavailable = stops.isEmpty
        ? null
        : origin == null
        ? 'Use My location to show the driving route.'
        : stops.any((p) => p == null)
        ? 'A home pin is missing. Select a pinned home or use Google Maps.'
        : null;
    if (stops.isEmpty || unavailable != null) {
      if (route == null && message == unavailable && !loading) return;
      _timer?.cancel();
      service.cancelPending();
      _generation++;
      _key = null;
      route = null;
      loading = false;
      message = unavailable;
      notifyListeners();
      return;
    }
    final key = stops.map((p) => '${p!.latitude},${p.longitude}').join(';');
    final moved =
        _origin == null ||
        const Distance().as(LengthUnit.Meter, _origin!, origin!) >= 40;
    if (!force &&
        key == _key &&
        (!moved ||
            (_attempt != null &&
                DateTime.now().difference(_attempt!).inSeconds < 15))) {
      return;
    }
    _key = key;
    _origin = origin;
    _attempt = DateTime.now();
    _timer?.cancel();
    service.cancelPending();
    final generation = ++_generation;
    route = null;
    message = null;
    loading = true;
    notifyListeners();
    // At least 1.1 seconds between interactive requests; moving GPS refreshes at most every 15 seconds.
    _timer = Timer(const Duration(milliseconds: 1100), () async {
      try {
        final result = await service.route(origin!, stops.cast<LatLng>());
        if (_disposed || generation != _generation) return;
        route = result;
      } catch (error) {
        if (_disposed || generation != _generation) return;
        message = error is WorkflowFailure
            ? error.message
            : 'Route unavailable. Retry or use Google Maps.';
      } finally {
        if (!_disposed && generation == _generation) {
          loading = false;
          notifyListeners();
        }
      }
    });
  }

  void pause() {
    _timer?.cancel();
    service.cancelPending();
    _generation++;
    _key = null;
    loading = false;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _generation++;
    service.close();
    super.dispose();
  }
}
