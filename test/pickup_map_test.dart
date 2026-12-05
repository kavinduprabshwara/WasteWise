import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wastewise/preferences.dart';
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
  final calls = <List<LatLng>>[];
  final origins = <LatLng>[];
  @override
  Future<RoadRoute> route(LatLng origin, List<LatLng> stops) async {
    calls.add(List.of(stops));
    origins.add(origin);
    return RoadRoute(
      points: [
        origin,
        LatLng(origin.latitude + 0.001, origin.longitude),
        ...stops,
      ],
      metres: 1000,
      seconds: 180,
    );
  }
}

class LiveMapRepository extends FakeRepository {
  final updates = StreamController<List<CollectionRequest>>();

  @override
  Stream<List<CollectionRequest>> watchRequests(UserProfile user) =>
      updates.stream;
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
      expect(find.text('Start route'), findsOneWidget);
      expect(
        find.textContaining('Trip route · 2 pinned homes'),
        findsOneWidget,
      );
      expect(find.byType(PolylineLayer), findsOneWidget);
      expect(
        tester
            .widget<PolylineLayer>(find.byType(PolylineLayer))
            .polylines
            .single
            .points
            .length,
        4,
      );
      // Centre the house before tapping, away from the attribution overlay.
      map.mapController!.move(const LatLng(6.053, 80.221), 16);
      await tester.pumpAndSettle();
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
  testWidgets(
    'pickup details pause map GPS and returning keeps the map camera',
    (tester) async {
      final repo = FakeRepository()
        ..rows.add(
          CollectionRequest('pinned01', {
            ...requestData('scheduled'),
            'latitude': 6.053,
            'longitude': 80.221,
          }),
        );
      final gps = SampleGps();
      addTearDown(gps.updates.close);
      final road = SampleRoadService();
      await tester.pumpWidget(
        MaterialApp(
          home: PickupMapScreen(
            repository: repo,
            user: profile(UserRole.collector),
            location: gps,
            tileProvider: BlankTiles(),
            routeService: road,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      const centre = LatLng(6.056, 80.23);
      map.mapController!.move(centre, 15);
      await tester.pumpAndSettle();
      expect(gps.updates.hasListener, isTrue);
      final routesBeforeDetails = road.calls.length;
      expect(routesBeforeDetails, greaterThan(0));

      await tester.tap(find.text('WW-PINNED01 · Test Resident'));
      await tester.pumpAndSettle();
      expect(find.text('Pickup details'), findsOneWidget);
      expect(gps.updates.hasListener, isFalse);
      gps.updates.add(at(6.07));
      await tester.pump(const Duration(seconds: 2));
      expect(road.calls, hasLength(routesBeforeDetails));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(gps.updates.hasListener, isTrue);
      expect(find.textContaining('Live GPS'), findsOneWidget);
      expect(map.mapController!.camera.center, centre);
      expect(map.mapController!.camera.zoom, 15);
      gps.updates.add(at(6.057));
      await tester.pumpAndSettle();
      final markers = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(markers.markers.last.point.latitude, 6.057);
    },
  );
  testWidgets('saved collector base filters nearby pins at 10, 20 and 50 km', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final user = profile(UserRole.collector);
    const base = LatLng(6.05, 80.22);
    final setup = await AppPreferences.load();
    await setup.setCollectorBase(user.id, base);
    setup.dispose();
    final preferences = await AppPreferences.load();
    addTearDown(preferences.dispose);
    final repo = FakeRepository()
      ..rows.addAll([
        for (final (id, latitude) in [
          ('near', 6.1),
          ('middle', 6.18),
          ('far', 6.38),
          ('outside', 6.65),
        ])
          CollectionRequest(id, {
            ...requestData('scheduled'),
            'latitude': latitude,
            'longitude': 80.22,
          }),
        CollectionRequest('unpinned', requestData('scheduled')),
      ]);
    final roads = SampleRoadService(), gps = SampleGps();
    addTearDown(gps.updates.close);
    await tester.pumpWidget(
      PreferencesScope(
        preferences: preferences,
        child: MaterialApp(
          home: PickupMapScreen(
            repository: repo,
            user: user,
            location: gps,
            tileProvider: BlankTiles(),
            routeService: roads,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Collector base'), findsOneWidget);
    expect(find.text('1 home pins · 1 awaiting pickup'), findsOneWidget);
    expect(roads.origins.single, base);
    expect(roads.calls.single, [const LatLng(6.1, 80.22)]);
    expect(
      find.textContaining('Start route includes all 5 stops'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<CircleLayer>(find.byType(CircleLayer))
          .circles
          .single
          .radius,
      10000,
    );

    for (final (label, expected) in [
      ('20 km', 2),
      ('50 km', 3),
      ('All pickups', 5),
    ]) {
      await tester.tap(find.byKey(const Key('collector-radius')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.textContaining('$expected awaiting pickup'), findsOneWidget);
    }
    expect(find.byType(CircleLayer), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('Pin missing'),
      150,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.textContaining('Pin missing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'all eleven house pins and their road route appear on the same map',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = FakeRepository()
        ..rows.addAll(
          List.generate(
            11,
            (i) => CollectionRequest('home$i', {
              ...requestData('scheduled'),
              'latitude': 6.05 + i / 1000,
              'longitude': 80.22 + i / 1000,
            }),
          ),
        );
      final roads = SampleRoadService(), gps = SampleGps();
      addTearDown(gps.updates.close);
      await tester.pumpWidget(
        MaterialApp(
          home: PickupMapScreen(
            repository: repo,
            user: profile(UserRole.collector),
            location: gps,
            tileProvider: BlankTiles(),
            routeService: roads,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('11 home pins · 11 awaiting pickup'), findsOneWidget);
      expect(find.text('Trip route · 11 pinned homes'), findsOneWidget);
      expect(
        tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers.length,
        12,
      );
      expect(roads.calls.last.length, 11);
      final line = tester
          .widget<PolylineLayer>(find.byType(PolylineLayer))
          .polylines
          .single
          .points;
      expect(line.length, 13); // GPS, returned bend and every house.
      expect(roads.calls.last.every(line.contains), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'map shows every pending trip and removes pins and routes as pickups finish',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = LiveMapRepository();
      addTearDown(repo.updates.close);
      final first = CollectionRequest('first', {
        ...requestData('scheduled'),
        'latitude': 6.05,
        'longitude': 80.22,
      });
      final second = CollectionRequest('second', {
        ...requestData('scheduled'),
        'tripId': 'trip2',
        'area': 'fort',
        'latitude': 6.06,
        'longitude': 80.23,
      });
      final third = CollectionRequest('third', {
        ...requestData('scheduled'),
        'tripId': 'trip2',
        'area': 'fort',
        'latitude': 6.07,
        'longitude': 80.24,
      });
      CollectionRequest collected(CollectionRequest request) =>
          CollectionRequest(request.id, {
            ...request.data,
            'status': 'collected',
          });
      final roads = SampleRoadService(), gps = SampleGps();
      addTearDown(gps.updates.close);
      await tester.pumpWidget(
        MaterialApp(
          home: PickupMapScreen(
            repository: repo,
            user: profile(UserRole.collector),
            location: gps,
            tileProvider: BlankTiles(),
            routeService: roads,
          ),
        ),
      );
      repo.updates.add([first, second, third]);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();
      expect(roads.calls.map((stops) => stops.length), [1, 2]);
      final layer = find.byType(PolylineLayer);
      expect(tester.widget<PolylineLayer>(layer).polylines, hasLength(2));
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Fort ·').last);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();
      expect(roads.calls[2], [
        const LatLng(6.06, 80.23),
        const LatLng(6.07, 80.24),
      ]);
      expect(
        tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers.length,
        4,
      );
      expect(
        tester.widget<PolylineLayer>(layer).polylines.last.points,
        contains(const LatLng(6.07, 80.24)),
      );

      repo.updates.add([first, collected(second), third]);
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('WW-SECOND, Test Resident, Scheduled'),
        findsNothing,
      );
      expect(find.text('2 home pins · 2 awaiting pickup'), findsOneWidget);
      expect(
        tester.widget<PolylineLayer>(layer).polylines.last.points,
        contains(const LatLng(6.07, 80.24)),
      );
      expect(roads.calls.last, [const LatLng(6.07, 80.24)]);

      repo.updates.add([first, collected(second), collected(third)]);
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButton<String>), findsNothing);
      expect(tester.widget<PolylineLayer>(layer).polylines, hasLength(1));
      expect(find.text('Start route'), findsOneWidget);

      repo.updates.add([collected(first), collected(second), collected(third)]);
      await tester.pumpAndSettle();
      expect(layer, findsNothing);
      expect(find.text('Start route'), findsNothing);
      expect(find.text('No pickups awaiting collection.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
