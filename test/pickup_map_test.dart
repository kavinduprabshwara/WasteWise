import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:wastewise/services/road_routes.dart';
import 'package:wastewise/models/collection.dart';
import 'package:wastewise/screens/pickup_map_screen.dart';
import 'package:wastewise/services/device_location.dart';
import 'package:wastewise/services/pickup_navigation.dart';
import 'cloud_workflow_test.dart' show FakeRepository, profile, requestData;

class BlankTiles extends TileProvider {
  final image = MemoryImage(
    File(
      'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
    ).readAsBytesSync(),
  );
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      image;
}

Position at(double latitude) => Position(
  longitude: 80.22,
  latitude: latitude,
  timestamp: DateTime.now(),
  accuracy: 8,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class SampleGps extends DeviceLocation {
  final updates = StreamController<Position>.broadcast();
  @override
  Future<Position> current() async => at(6.05);
  @override
  Stream<Position> changes() => updates.stream;
}

class SampleRoadService extends RoadRouteService {
  @override
  Future<RoadRoute> route(LatLng origin, List<LatLng> stops) async => RoadRoute(
    points: [
      origin,
      LatLng(origin.latitude + 0.001, origin.longitude),
      ...stops,
    ],
    metres: 1000,
    seconds: 180,
  );
}

void main() {
  test(
    'coordinates validate without inventing a point for a missing address',
    () {
      expect(pickupPoint(null, null), isNull);
      expect(pickupPoint(91, 80), isNull);
      expect(pickupPoint(double.nan, 80), isNull);
      expect(pickupPoint(6.05, 80.22)!.latitude, 6.05);
    },
  );
  test(
    'navigation uses exact home coordinates and preserves all stops in portable groups',
    () {
      final stops = List.generate(
        11,
        (i) => CollectionRequest('home$i', {
          ...requestData('scheduled'),
          'latitude': 6.0 + i / 100,
          'longitude': 80.2,
        }),
      );
      final groups = navigationGroups(stops);
      expect(groups.map((g) => g.length), [4, 4, 3]);
      expect(groups.expand((g) => g).map((r) => r.id), stops.map((r) => r.id));
      final uri = pickupDirections(groups.first);
      expect(uri.queryParameters['destination'], '6.03,80.2');
      expect(uri.queryParameters['waypoints']!.split('|'), [
        '6.0,80.2',
        '6.01,80.2',
        '6.02,80.2',
      ]);
      expect(uri.queryParameters['dir_action'], 'navigate');
      expect(() => pickupDirections(stops), throwsA(isA<WorkflowFailure>()));
    },
  );
  test(
    'a missing home pin uses the address for directions rather than a fabricated marker',
    () {
      final request = CollectionRequest('missing', requestData('scheduled'));
      expect(
        pickupDirections([request]).queryParameters['destination'],
        '12 Test Road',
      );
    },
  );
  testWidgets(
    'collector map shows assigned homes and updates its live GPS marker',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = FakeRepository()
        ..rows.addAll([
          CollectionRequest('pinned01', {
            ...requestData('scheduled'),
            'latitude': 6.053,
            'longitude': 80.221,
          }),
          CollectionRequest('pinned02', {
            ...requestData('scheduled'),
            'latitude': 6.058,
            'longitude': 80.225,
          }),
          CollectionRequest('missing1', requestData('scheduled')),
          CollectionRequest('another1', {
            ...requestData('scheduled'),
            'collectorId': 'another-collector',
            'latitude': 6.06,
            'longitude': 80.23,
          }),
        ]);
      final gps = SampleGps();
      addTearDown(gps.updates.close);
      await tester.pumpWidget(
        MaterialApp(
          home: PickupMapScreen(
            repository: repo,
            user: profile(UserRole.collector),
            location: gps,
            tileProvider: BlankTiles(),
            routeService: SampleRoadService(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 home pins · 3 awaiting pickup'), findsOneWidget);
      expect(
        find.textContaining('1 pickups have no saved pin'),
        findsOneWidget,
      );
      expect(find.textContaining('Live GPS'), findsOneWidget);
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final initialZoom = map.mapController!.camera.zoom;
      await tester.tap(find.byKey(const Key('map-zoom-out')));
      await tester.pumpAndSettle();
      expect(map.mapController!.camera.zoom, closeTo(initialZoom - 1, 0.01));
      await tester.tap(find.byKey(const Key('map-zoom-in')));
      await tester.pumpAndSettle();
      expect(map.mapController!.camera.zoom, closeTo(initialZoom, 0.01));
      await tester.tap(find.byKey(const Key('map-nearby-streets')));
      await tester.pumpAndSettle();
      expect(map.mapController!.camera.zoom, 16);

      final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(layer.markers.length, 3);
      expect(layer.markers.last.point.latitude, 6.05);
      gps.updates.add(at(6.055));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MarkerLayer>(find.byType(MarkerLayer))
            .markers
            .last
            .point
            .latitude,
        6.055,
      );
      expect(find.text('Navigate stops 1–3'), findsOneWidget);
      expect(find.byType(PolylineLayer), findsNothing);
      await tester.tap(find.byTooltip('WW-PINNED01, Test Resident, Scheduled'));
      await tester.pumpAndSettle();
      expect(find.text('1.0 km · approx. 3 min'), findsOneWidget);
      final roads = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
      expect(roads.polylines.single.points.length, 3);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
