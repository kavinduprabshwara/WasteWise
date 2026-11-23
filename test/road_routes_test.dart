import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:wastewise/models/collection.dart';
import 'package:wastewise/services/road_routes.dart';
import 'package:wastewise/services/route_preview.dart';

const start = LatLng(6.0, 80.0),
    home = LatLng(6.1, 80.1),
    other = LatLng(6.2, 80.2);
Map<String, dynamic> result() => {
  'code': 'Ok',
  'routes': [
    {
      'distance': 1234.5,
      'duration': 185,
      'geometry': {
        'coordinates': [
          [80.0, 6.0],
          [80.05, 6.04],
          [80.1, 6.1],
        ],
      },
    },
  ],
  'waypoints': [
    {'distance': 0},
    {'distance': 65},
  ],
};

class ControlledRoads extends RoadRouteService {
  final calls = <Completer<RoadRoute>>[];
  @override
  Future<RoadRoute> route(LatLng origin, List<LatLng> stops) {
    final call = Completer<RoadRoute>();
    calls.add(call);
    return call.future;
  }
}

void main() {
  test(
    'routing sends longitude/latitude in stop order and uses returned road geometry',
    () async {
      late Uri sent;
      final service = RoadRouteService(
        client: MockClient((request) async {
          sent = request.url;
          return http.Response(jsonEncode(result()), 200);
        }),
      );
      addTearDown(service.close);
      final route = await service.route(start, [home, other]);
      expect(sent.path, endsWith('/80.0,6.0;80.1,6.1;80.2,6.2'));
      expect(sent.queryParameters['geometries'], 'geojson');
      expect(route.points.length, 3);
      expect(route.points[1].latitude, 6.04);
      expect(route.metres, 1234.5);
      expect(route.seconds, 185);
      expect(route.offRoadPin, isTrue);
    },
  );
  test(
    'no road route and invalid geometry produce an error rather than a straight fallback',
    () async {
      for (final payload in [
        {'code': 'NoRoute', 'routes': []},
        {
          'code': 'Ok',
          'routes': [
            {
              'distance': 1,
              'duration': 1,
              'geometry': {
                'coordinates': [
                  [80, 91],
                  [80, 6],
                ],
              },
            },
          ],
        },
      ]) {
        final service = RoadRouteService(
          client: MockClient(
            (_) async => http.Response(jsonEncode(payload), 200),
          ),
        );
        await expectLater(
          service.route(start, [home]),
          throwsA(isA<WorkflowFailure>()),
        );
        service.close();
      }
    },
  );
  test('rate limit returns an understandable retry error', () async {
    final service = RoadRouteService(
      client: MockClient((_) async => http.Response('', 429)),
    );
    addTearDown(service.close);
    await expectLater(
      service.route(start, [home]),
      throwsA(
        isA<WorkflowFailure>().having(
          (e) => e.message,
          'message',
          contains('busy'),
        ),
      ),
    );
  });
  testWidgets(
    'late route response cannot replace the newly selected house route',
    (tester) async {
      final service = ControlledRoads(), preview = RoutePreview(service);
      addTearDown(preview.dispose);
      preview.update(start, [home]);
      await tester.pump(const Duration(milliseconds: 1200));
      preview.update(start, [other]);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(service.calls.length, 2);
      service.calls[1].complete(
        const RoadRoute(points: [start, other], metres: 2000, seconds: 240),
      );
      await tester.pump();
      service.calls[0].complete(
        const RoadRoute(points: [start, home], metres: 1000, seconds: 120),
      );
      await tester.pump();
      expect(preview.route!.points.last, other);
    },
  );
  testWidgets('missing GPS/home pins never request or draw a made-up route', (
    tester,
  ) async {
    final service = ControlledRoads(), preview = RoutePreview(service);
    addTearDown(preview.dispose);
    preview.update(null, [home]);
    await tester.pump(const Duration(seconds: 2));
    expect(service.calls, isEmpty);
    expect(preview.route, isNull);
    preview.update(start, [null]);
    await tester.pump(const Duration(seconds: 2));
    expect(service.calls, isEmpty);
    expect(preview.message, contains('home pin'));
  });
  testWidgets(
    'rapid target changes are debounced into a single routing request',
    (tester) async {
      final service = ControlledRoads(), preview = RoutePreview(service);
      addTearDown(preview.dispose);
      preview.update(start, [home]);
      await tester.pump(const Duration(milliseconds: 500));
      preview.update(start, [other]);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(service.calls.length, 1);
      service.calls.single.complete(
        const RoadRoute(points: [start, other], metres: 2000, seconds: 240),
      );
      await tester.pump();
      expect(preview.route!.points.last, other);
    },
  );
  test(
    'large trips join every returned road section without omitting a home',
    () async {
      final calls = <List<LatLng>>[];
      final service = RoadRouteService(
        client: MockClient((request) async {
          final coords = request.url.pathSegments.last.split(';').map((p) {
            final pair = p.split(',').map(double.parse).toList();
            return LatLng(pair[1], pair[0]);
          }).toList();
          calls.add(coords);
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {
                  'distance': 100,
                  'duration': 60,
                  'geometry': {
                    'coordinates': coords
                        .map((p) => [p.longitude, p.latitude])
                        .toList(),
                  },
                },
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(service.close);
      final stops = List.generate(101, (i) => LatLng(6.1 + i / 10000, 80.1));
      final route = await service.route(start, stops);
      expect(calls.map((c) => c.length), [91, 12]);
      expect(route.points, [start, ...stops]);
      expect(route.metres, 200);
      expect(route.seconds, 120);
    },
  );
}
