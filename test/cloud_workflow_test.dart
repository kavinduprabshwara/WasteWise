import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/connected_app.dart';
import 'package:wastewise/data/collection_repository.dart';
import 'package:wastewise/models/collection.dart';
import 'package:wastewise/screens/cloud_request_screen.dart';
import 'package:wastewise/screens/connected_home.dart';
import 'package:wastewise/screens/collection_detail_screen.dart';
import 'package:wastewise/services/resident_auth.dart';
import 'package:wastewise/resident_access.dart';

UserProfile profile(UserRole role) => UserProfile('test-user', {
  'name': 'Test Resident',
  'email': 'test@example.com',
  'phone': '0771234567',
  'address': '12 Test Road',
  'area': 'galle',
  'latitude': role == UserRole.resident ? 6.053 : null,
  'longitude': role == UserRole.resident ? 80.221 : null,
  'role': role.name,
});
Map<String, dynamic> requestData(String status) => {
  'residentId': 'test-user',
  'residentName': 'Test Resident',
  'phone': '0771234567',
  'address': '12 Test Road',
  'area': 'galle',
  'latitude': null,
  'longitude': null,
  'materials': ['plastic', 'paper'],
  'bags': 2,
  'preferredDate': Timestamp.fromDate(
    DateTime.now().add(const Duration(days: 1)),
  ),
  'notes': '',
  'photo': '',
  'status': status,
  'collectorId': 'test-user',
  'collectorName': 'Test Collector',
  'confirmedDate': Timestamp.now(),
  'tripId': 'trip1',
  'missedReason': status == 'missed' ? 'Resident unavailable' : '',
  'createdAt': Timestamp.now(),
  'updatedAt': Timestamp.now(),
  'receivedAt': status == 'received' ? Timestamp.now() : null,
  'weights': {'plastic': 2.5, 'paper': 1.0, 'cardboard': 0.0},
};

class FakeRepository implements CollectionRepository {
  int submissions = 0;
  @override
  Future<int> prepareAutomaticPlanning(UserProfile actor) async => 0;
  int peopleLoads = 0;
  UserRole? provisionedRole;
  String? provisionedEmail;
  Map<String, dynamic>? savedProfile;
  bool cachedPeopleEmpty = false;
  WorkflowFailure? failure;
  Map<String, dynamic>? submitted;
  final rows = <CollectionRequest>[];
  @override
  Future<void> saveProfile(
    Map<String, dynamic> fields, {
    required bool create,
  }) async {
    savedProfile = Map<String, dynamic>.from(fields);
  }

  @override
  Future<void> createStaffAccount(
    UserProfile coordinator, {
    required String name,
    required String email,
    required String phone,
    required String temporaryPassword,
    required UserRole role,
  }) async {
    provisionedRole = role;
    provisionedEmail = email;
  }

  @override
  ResidentAccount get account =>
      const ResidentAccount(id: 'test-user', email: 'test@example.com');
  @override
  Stream<List<CollectionRequest>> watchRequests(UserProfile user) =>
      Stream.value(rows);
  @override
  Stream<List<PickupTrip>> watchTrips(UserProfile user) => Stream.value([]);
  @override
  Future<List<UserProfile>> loadPeople() async {
    peopleLoads++;
    return [
      profile(UserRole.coordinator),
      UserProfile('worker', {
        'name': 'Worker',
        'email': 'worker@example.com',
        'role': 'collector',
      }),
    ];
  }

  @override
  Future<List<PickupTrip>> loadTrips(UserProfile user) async => [];

  @override
  Stream<List<UserProfile>> watchPeople() => Stream.value(
    cachedPeopleEmpty
        ? []
        : [
            profile(UserRole.coordinator),
            UserProfile('worker', {
              'name': 'Worker',
              'email': 'worker@example.com',
              'role': 'collector',
            }),
          ],
  );
  @override
  Stream<CollectionRequest?> watchRequest(String id) =>
      Stream.value(rows.where((r) => r.id == id).firstOrNull);
  @override
  Stream<List<Map<String, dynamic>>> watchEvents(String id) => Stream.value([]);
  @override
  Future<String> createRequest(
    UserProfile user,
    Map<String, dynamic> data,
  ) async {
    submissions++;
    if (failure != null) throw failure!;
    submitted = data;
    rows.add(
      CollectionRequest('created-request', {
        ...requestData('requested'),
        ...data,
        'confirmedDate': null,
        'collectorId': null,
        'collectorName': null,
      }),
    );
    return 'created-request';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> fillRequest(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('cloud-material-paper')));
  await tester.tap(find.byKey(const Key('cloud-material-paper')));
  await tester.ensureVisible(find.byKey(const Key('cloud-date')));
  await tester.tap(find.byKey(const Key('cloud-date')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

class _ActiveAuth extends Fake implements ResidentAuth {
  @override
  Stream<ResidentAccount?> authStateChanges() => Stream.value(
    const ResidentAccount(id: 'test-user', email: 'test@example.com'),
  );
}

class _CoordinatorRepository extends FakeRepository {
  @override
  Stream<UserProfile?> watchProfile() =>
      Stream.value(profile(UserRole.coordinator));
}

class _InterruptedRepository extends FakeRepository {
  int subscriptions = 0;

  @override
  Stream<List<CollectionRequest>> watchRequests(UserProfile user) =>
      subscriptions++ == 0
      ? Stream.error(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        )
      : super.watchRequests(user);
}

void main() {
  testWidgets(
    'long request lists build visible rows and search the whole list',
    (tester) async {
      final repo = FakeRepository()
        ..rows.addAll(
          List.generate(
            200,
            (index) => CollectionRequest(
              'p${index.toString().padLeft(7, '0')}',
              requestData('requested'),
            ),
          ),
        );
      await tester.pumpWidget(
        MaterialApp(
          home: ConnectedHome(
            repository: repo,
            user: profile(UserRole.coordinator),
            onExit: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();
      expect(find.text('200 matching requests'), findsOneWidget);
      const last = ValueKey('p0000199');
      expect(find.byKey(last), findsNothing);

      await tester.enterText(find.byType(TextField), 'WW-P0000199');
      await tester.pumpAndSettle();
      expect(find.text('1 matching requests'), findsOneWidget);
      expect(find.byKey(last), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'WW-P0000199',
      );
      expect(find.byKey(last), findsOneWidget);
      expect(find.text('1 matching requests'), findsOneWidget);
    },
  );

  testWidgets('connection feedback lets the dashboard retry and recover', (
    tester,
  ) async {
    final repo = _InterruptedRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ConnectedHome(
          repository: repo,
          user: profile(UserRole.resident),
          onExit: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(find.text('Connection unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.subscriptions, 2);
    expect(find.text('Hello, Test Resident.'), findsOneWidget);
    expect(find.text('Connection unavailable'), findsNothing);
  });

  testWidgets('back closes request details before returning to Overview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _CoordinatorRepository()
      ..rows.add(CollectionRequest('sample01', requestData('requested')));
    await tester.pumpWidget(
      ResidentAccess(
        auth: _ActiveAuth(),
        showWelcome: false,
        signedInBuilder: (account, onExit) =>
            ConnectedApp(account: account, repository: repo, onExit: onExit),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View request'));
    await tester.pumpAndSettle();
    expect(find.byType(CollectionDetailScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CollectionDetailScreen), findsNothing);
    expect(find.text('1 matching requests'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Hello, Test Resident.'), findsOneWidget);
    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Test Resident.'), findsOneWidget);
  });

  for (final role in UserRole.values) {
    for (final size in [const Size(320, 720), const Size(1440, 960)]) {
      testWidgets('${role.name} dashboard fits ${size.width.toInt()}px', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = FakeRepository();
        await tester.pumpWidget(
          MaterialApp(
            home: ConnectedHome(
              repository: repo,
              user: profile(role),
              onExit: () async {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hello, Test Resident.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Requests'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (role == UserRole.coordinator || role == UserRole.collector) {
          await tester.tap(find.text('Trips'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        if (role == UserRole.coordinator || role == UserRole.centre) {
          await tester.tap(find.text('Reports'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        if (role == UserRole.coordinator) {
          await tester.tap(find.text('Team'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets(
    'trip planner loads complete staff options instead of an empty cache',
    (tester) async {
      final repo = FakeRepository()..cachedPeopleEmpty = true;
      repo.rows.add(CollectionRequest('pending', requestData('requested')));
      await tester.pumpWidget(
        MaterialApp(
          home: ConnectedHome(
            repository: repo,
            user: profile(UserRole.coordinator),
            onExit: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan trip'));
      await tester.pumpAndSettle();
      expect(repo.peopleLoads, 1);
      expect(find.text('Plan an area trip'), findsOneWidget);
      expect(find.textContaining('No collectors are available'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'coordinator provisions a driver through Team without public staff signup',
    (tester) async {
      final repo = FakeRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: ConnectedHome(
            repository: repo,
            user: profile(UserRole.coordinator),
            onExit: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add staff account'));
      await tester.pumpAndSettle();
      for (final entry in {
        'Staff full name': 'Known Worker',
        'Staff email': 'worker@example.com',
        'Staff phone': '0771234567',
      }.entries) {
        await tester.enterText(
          find.widgetWithText(TextFormField, entry.key),
          entry.value,
        );
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create staff account'));
      await tester.pumpAndSettle();
      expect(repo.provisionedRole, UserRole.collector);
      expect(repo.provisionedEmail, 'worker@example.com');
      expect(find.text('Staff account ready'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed cloud write keeps the form and allows retry', (
    tester,
  ) async {
    final repo = FakeRepository()
      ..failure = const WorkflowFailure(
        'Check your internet connection and try again.',
      );
    await tester.pumpWidget(
      MaterialApp(
        home: CloudRequestScreen(
          repository: repo,
          user: profile(UserRole.resident),
        ),
      ),
    );
    await fillRequest(tester);
    await tester.ensureVisible(find.byKey(const Key('cloud-submit')));
    await tester.tap(find.byKey(const Key('cloud-submit')));
    await tester.pumpAndSettle();
    expect(repo.submissions, 1);
    expect(
      find.text('Check your internet connection and try again.'),
      findsOneWidget,
    );
    expect(repo.rows, isEmpty);
    expect(find.byType(CloudRequestScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'resident submits a saved request and opens its real Requested detail',
    (tester) async {
      final repo = FakeRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: ConnectedHome(
            repository: repo,
            user: profile(UserRole.resident),
            onExit: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open pickup map'), findsNothing);
      expect(find.text('Start route'), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('connected-request')));
      await tester.tap(find.byKey(const Key('connected-request')));
      await tester.pumpAndSettle();
      await fillRequest(tester);
      await tester.ensureVisible(find.byKey(const Key('cloud-submit')));
      await tester.tap(find.byKey(const Key('cloud-submit')));
      await tester.pumpAndSettle();
      expect(repo.submissions, 1);
      expect(repo.submitted!['address'], '12 Test Road');
      expect(repo.submitted!['area'], profile(UserRole.resident).area);
      expect(repo.submitted!['latitude'], 6.053);
      expect(find.byType(CollectionDetailScreen), findsOneWidget);
      expect(find.textContaining('not a confirmed booking'), findsOneWidget);
      expect(find.text('Record centre receipt'), findsNothing);
      expect(find.text('Mark collected'), findsNothing);
      expect(find.text('Directions to this home'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('changing the pickup address requires a new home pin', (
    tester,
  ) async {
    final repo = FakeRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: CloudRequestScreen(
          repository: repo,
          user: profile(UserRole.resident),
        ),
      ),
    );
    await fillRequest(tester);
    final address = find.byKey(const Key('cloud-address'));
    await tester.ensureVisible(address);
    await tester.enterText(address, '14 Test Road');
    final submit = find.byKey(const Key('cloud-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repo.submissions, 0);
    expect(
      find.text('Choose the home pin for this pickup address.'),
      findsOneWidget,
    );
  });
  testWidgets('missed request shows rescheduling and preserves its reason', (
    tester,
  ) async {
    final repo = FakeRepository()
      ..rows.add(CollectionRequest('missed-request', requestData('missed')));
    await tester.pumpWidget(
      MaterialApp(
        home: CollectionDetailScreen(
          repository: repo,
          user: profile(UserRole.coordinator),
          requestId: 'missed-request',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Reschedule pickup'), findsOneWidget);
    expect(
      find.textContaining('remains open for rescheduling'),
      findsOneWidget,
    );
    expect(find.text('Last scheduled date'), findsOneWidget);
    expect(find.text('Directions to this home'), findsOneWidget);
  });
  testWidgets(
    'summary uses received weights and excludes unreceived estimates',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportsPanel(
              requests: [
                CollectionRequest('received', requestData('received')),
                CollectionRequest('unreceived', requestData('collected')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3.50'), findsOneWidget);
      expect(find.text('2.50'), findsOneWidget);
      expect(find.text('Copy CSV report'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'request validation rejects unsupported materials and partial coordinates',
    () {
      final data = requestData('requested');
      validateRequestInput(data);
      expect(
        () => validateRequestInput({
          ...data,
          'materials': ['metal'],
        }),
        throwsA(isA<WorkflowFailure>()),
      );
      expect(
        () =>
            validateRequestInput({...data, 'latitude': 6.0, 'longitude': null}),
        throwsA(isA<WorkflowFailure>()),
      );
      expect(
        () => validateRequestInput({...data, 'bags': 11}),
        throwsA(isA<WorkflowFailure>()),
      );
    },
  );
}
