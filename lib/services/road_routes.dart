import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/collection.dart';

class RoadRoute {
  const RoadRoute({
    required this.points,
    required this.metres,
    required this.seconds,
    this.offRoadPin = false,
  });
  final List<LatLng> points;
  final double metres, seconds;
  final bool offRoadPin;
}

class RoadRouteService {
  RoadRouteService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'ROUTING_BASE_URL',
            defaultValue: 'https://router.project-osrm.org',
          );
  final http.Client _client;
  final String _baseUrl;

  int _generation = 0;
  void cancelPending() => _generation++;

  Future<RoadRoute> route(LatLng origin, List<LatLng> stops) async {
    if (stops.isEmpty) throw const WorkflowFailure('No home pins to route.');
    final generation = ++_generation;
    final points = <LatLng>[];
    var metres = 0.0, seconds = 0.0;
    var offRoad = false;
    var start = origin;
    // Small sequential provider requests; all returned segments share an endpoint.
    for (var offset = 0; offset < stops.length; offset += 90) {
      if (offset > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
      }
      if (generation != _generation) {
        throw const WorkflowFailure('Route cancelled.');
      }
      final part = await _segment(
        start,
        stops.sublist(offset, (offset + 90).clamp(0, stops.length)),
      );
      if (generation != _generation) {
        throw const WorkflowFailure('Route cancelled.');
      }
      if (points.isNotEmpty && points.last != part.points.first) {
        throw const WorkflowFailure(
          'Route sections could not be joined on the road. Retry or use Google Maps.',
        );
      }
      points.addAll(points.isEmpty ? part.points : part.points.skip(1));
      metres += part.metres;
      seconds += part.seconds;
      offRoad = offRoad || part.offRoadPin;
      start = part.points.last;
    }
    return RoadRoute(
      points: points,
      metres: metres,
      seconds: seconds,
      offRoadPin: offRoad,
    );
  }

  Future<RoadRoute> _segment(LatLng origin, List<LatLng> stops) async {
    if (stops.isEmpty || stops.length > 90) {
      throw const WorkflowFailure('Unable to build this road-route section.');
    }
    final coordinates = [
      origin,
      ...stops,
    ].map((p) => '${p.longitude},${p.latitude}').join(';');
    final uri =
        Uri.parse(
          '${_baseUrl.replaceAll(RegExp(r'/$'), '')}/route/v1/driving/$coordinates',
        ).replace(
          queryParameters: {
            'overview': 'full',
            'geometries': 'geojson',
            'steps': 'false',
            'alternatives': 'false',
            'generate_hints': 'false',
          },
        );
    try {
      final response = await _client
          .get(
            uri,
            headers: kIsWeb
                ? null
                : {
                    'User-Agent':
                        'WasteWise/1.0 (lk.wastewise.wastewise; academic project)',
                  },
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 429) {
        throw const WorkflowFailure(
          'Route service is busy. Retry shortly or use Google Maps.',
        );
      }
      if (response.statusCode != 200) {
        throw const WorkflowFailure(
          'Unable to load a driving route. Retry or use Google Maps.',
        );
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['code'] != 'Ok' ||
          (data['routes'] as List?)?.isNotEmpty != true) {
        throw const WorkflowFailure(
          'No driving route found. Check the home pins or use Google Maps.',
        );
      }
      final result = (data['routes'] as List).first as Map<String, dynamic>;
      final geometry = result['geometry'] as Map<String, dynamic>;
      final points = (geometry['coordinates'] as List).map((item) {
        final pair = item as List;
        final lon = (pair[0] as num).toDouble(),
            lat = (pair[1] as num).toDouble();
        if (!lat.isFinite ||
            !lon.isFinite ||
            lat.abs() > 90 ||
            lon.abs() > 180) {
          throw const FormatException('Invalid road geometry');
        }
        return LatLng(lat, lon);
      }).toList();
      final metres = (result['distance'] as num).toDouble(),
          seconds = (result['duration'] as num).toDouble();
      if (points.length < 2 ||
          !metres.isFinite ||
          !seconds.isFinite ||
          metres < 0 ||
          seconds < 0) {
        throw const FormatException('Invalid route');
      }
      final waypoints = data['waypoints'] as List? ?? [];
      return RoadRoute(
        points: points,
        metres: metres,
        seconds: seconds,
        offRoadPin: waypoints.any(
          (p) => ((p as Map)['distance'] as num? ?? 0) > 50,
        ),
      );
    } on WorkflowFailure {
      rethrow;
    } catch (_) {
      throw const WorkflowFailure(
        'Driving route is unavailable. Check internet, retry or use Google Maps.',
      );
    }
  }

  void close() {
    cancelPending();
    _client.close();
  }
}
