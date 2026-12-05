import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:wastewise/models/collection.dart';
import 'package:wastewise/services/google_maps_launcher.dart';
import 'package:wastewise/services/pickup_navigation.dart';
import 'package:wastewise/widgets/start_route_button.dart';
import 'cloud_workflow_test.dart' show profile, requestData;

List<CollectionRequest> homes(
  int count, {
  String trip = 'trip1',
  String area = 'galle',
}) => List.generate(
  count,
  (i) => CollectionRequest('home${i.toString().padLeft(3, '0')}', {
    ...requestData('scheduled'),
    'tripId': trip,
    'area': area,
    'confirmedDate': Timestamp.fromDate(DateTime(2026, 11, 23)),
    'latitude': 6.0 + i / 100,
    'longitude': 80.2,
  }),
);

class FakeMaps extends GoogleMapsLauncher {
  bool native = true, nativeOpens = true, browserOpens = true;
  final nativeUrls = <Uri>[], browserUrls = <Uri>[];
  @override
  Future<bool> hasNativeMaps() async => native;
  @override
  Future<bool> openNative(Uri uri) async {
    nativeUrls.add(uri);
    return nativeOpens;
  }

  @override
  Future<bool> openBrowser(Uri uri) async {
    browserUrls.add(uri);
    return browserOpens;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('native and browser parts preserve all 23 destinations in order', () {
    final stops = homes(23);
    for (final limit in [9, 4]) {
      final parts = navigationGroups(stops, maxStops: limit);
      expect(parts.expand((p) => p).map((p) => p.id), stops.map((p) => p.id));
      expect(
        parts.map((p) => p.length),
        limit == 9 ? [9, 9, 5] : [4, 4, 4, 4, 4, 3],
      );
      for (final part in parts) {
        final uri = pickupDirections(part, maxStops: limit);
        expect(
          uri.queryParameters['origin'],
          isNull,
        ); // Maps uses current location.
        expect(uri.queryParameters['travelmode'], 'driving');
        expect(uri.queryParameters['dir_action'], 'navigate');
        final destinations = [
          if (uri.queryParameters.containsKey('waypoints'))
            ...uri.queryParameters['waypoints']!.split('|'),
          uri.queryParameters['destination']!,
        ];
        expect(destinations, part.map(pickupDestination));
      }
    }
  });

  test('encoded long addresses split safely rather than losing stops', () {
    final stops = List.generate(
      9,
      (i) => CollectionRequest('address$i', {
        ...requestData('scheduled'),
        'address': '${'Long road & lane '.padRight(220, 'x')} $i',
      }),
    );
    final parts = navigationGroups(stops, maxStops: 9);
    expect(parts.length, greaterThan(1));
    expect(parts.expand((p) => p).length, 9);
    expect(
      parts.every(
        (p) => pickupDirections(p, maxStops: 9).toString().length <= 2000,
      ),
      isTrue,
    );
    expect(
      () => navigationGroups([
        CollectionRequest('too-long', {
          ...requestData('scheduled'),
          'address': 'a' * 2100,
        }),
      ]),
      throwsA(isA<WorkflowFailure>()),
    );
    expect(() => pickupDirections([]), throwsA(isA<WorkflowFailure>()));
  });

  test('route includes only own pending pickups and keeps trips separate', () {
    final rows = [
      ...homes(2),
      ...homes(1, trip: 'trip2'),
      CollectionRequest('collected', {
        ...homes(1).single.data,
        'status': 'collected',
      }),
      CollectionRequest('other', {
        ...homes(1).single.data,
        'collectorId': 'other',
      }),
    ];
    final stops = pendingRouteStops(profile(UserRole.collector), rows);
    expect(stops.length, 3);
    expect(routeTrips(stops).length, 2);
    expect(
      pendingRouteStops(
        profile(UserRole.collector),
        rows,
        tripId: 'trip1',
      ).length,
      2,
    );
    expect(pendingRouteStops(profile(UserRole.resident), rows), isEmpty);
  });

  test(
    'Android bridge checks installation and passes the exact Google URL',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(GoogleMapsLauncher.channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(GoogleMapsLauncher.channel, null),
      );
      final uri = pickupDirections(homes(3));
      expect(await const GoogleMapsLauncher().open(uri), isTrue);
      expect(calls.map((c) => c.method), ['hasGoogleMaps', 'openGoogleMaps']);
      expect(calls.last.arguments, uri.toString());
    },
  );

  Future<void> mount(
    WidgetTester tester,
    FakeMaps maps,
    List<CollectionRequest> rows, {
    String? tripId,
    LatLng? origin,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StartRouteButton(
            user: profile(UserRole.collector),
            requests: rows,
            tripId: tripId,
            origin: origin,
            launcher: maps,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start route'));
    await tester.pumpAndSettle();
  }

  testWidgets('one trip opens all nine homes directly in native Maps', (
    tester,
  ) async {
    final maps = FakeMaps();
    await mount(tester, maps, homes(9));
    expect(maps.nativeUrls.length, 1);
    expect(
      maps.nativeUrls.single.queryParameters['waypoints']!.split('|').length,
      8,
    );
    expect(maps.browserUrls, isEmpty);
    expect(find.text('Choose a trip'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multiple trips ask which date/area instead of merging them', (
    tester,
  ) async {
    final maps = FakeMaps();
    await mount(tester, maps, [
      ...homes(2),
      ...homes(3, trip: 'trip2', area: 'fort'),
    ]);
    expect(find.text('Choose a trip'), findsOneWidget);
    expect(maps.nativeUrls, isEmpty);
    await tester.tap(find.textContaining('Fort ·'));
    await tester.pumpAndSettle();
    expect(
      maps.nativeUrls.single.queryParameters['waypoints']!.split('|').length,
      2,
    );
  });

  testWidgets('native route parts retain the remaining homes on return', (
    tester,
  ) async {
    final maps = FakeMaps();
    await mount(tester, maps, homes(11), origin: const LatLng(6.05, 80.22));
    expect(find.textContaining('11 pickups are included'), findsOneWidget);
    await tester.tap(find.text('Part 1 · stops 1–9'));
    await tester.pumpAndSettle();
    expect(find.text('Part 2 · stops 10–11'), findsOneWidget);
    await tester.tap(find.text('Part 2 · stops 10–11'));
    await tester.pumpAndSettle();
    expect(maps.nativeUrls.length, 2);
    expect(maps.nativeUrls.first.queryParameters['origin'], '6.05,80.22');
    expect(maps.nativeUrls.last.queryParameters['origin'], isNull);
    expect(
      maps.nativeUrls.last.queryParameters['destination'],
      pickupDestination(homes(11).last),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('native launch failure re-groups for four-stop browser links', (
    tester,
  ) async {
    final maps = FakeMaps()..nativeOpens = false;
    await mount(tester, maps, homes(6));
    expect(find.text('Route parts'), findsOneWidget);
    expect(find.text('Part 1 · stops 1–4'), findsOneWidget);
    expect(find.text('Part 2 · stops 5–6'), findsOneWidget);
    await tester.tap(find.text('Part 1 · stops 1–4'));
    await tester.pumpAndSettle();
    expect(
      maps.browserUrls.single.queryParameters['waypoints']!.split('|').length,
      3,
    );
  });

  testWidgets('browser limit, missing pins and cancellation are explicit', (
    tester,
  ) async {
    final maps = FakeMaps()..native = false;
    final rows = homes(5);
    rows[0] = CollectionRequest('no-pin', {
      ...rows.first.data,
      'latitude': null,
      'longitude': null,
    });
    await mount(tester, maps, rows);
    expect(find.text('Check pickup addresses'), findsOneWidget);
    expect(maps.browserUrls, isEmpty);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(maps.browserUrls, isEmpty);
    await tester.tap(find.text('Start route'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use addresses'));
    await tester.pumpAndSettle();
    expect(find.text('Part 2 · stops 5–5'), findsOneWidget);
  });

  testWidgets(
    'completed or other-collector requests cannot enable Start route',
    (tester) async {
      final maps = FakeMaps();
      final row = CollectionRequest('other', {
        ...homes(1).single.data,
        'collectorId': 'other',
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StartRouteButton(
              user: profile(UserRole.collector),
              requests: [row],
              launcher: maps,
            ),
          ),
        ),
      );
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
    },
  );
}
