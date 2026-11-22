import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/resident_access.dart';
import 'package:wastewise/screens/request_pickup_screen.dart';
import 'package:wastewise/services/resident_auth.dart';
import 'package:wastewise/models/pickup_request.dart';

class FakeAuth implements ResidentAuth {
  FakeAuth({this.user});
  ResidentAccount? user;
  final events = StreamController<ResidentAccount?>.broadcast();
  int signInCalls = 0;
  int registerCalls = 0;
  String? submittedEmail;
  String? submittedPassword;
  AuthFailure? failure;
  Completer<void>? pending;

  void emit(ResidentAccount? value) {
    user = value;
    events.add(value);
  }

  @override
  Stream<ResidentAccount?> authStateChanges() async* {
    yield user;
    yield* events.stream;
  }

  Future<void> authenticate(String email, String password) async {
    submittedEmail = email;
    submittedPassword = password;
    if (pending != null) await pending!.future;
    if (failure != null) throw failure!;
    emit(ResidentAccount(id: email, email: email));
  }

  @override
  Future<void> signIn(String email, String password) {
    signInCalls++;
    return authenticate(email, password);
  }

  @override
  Future<void> register(String email, String password) {
    registerCalls++;
    return authenticate(email, password);
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {
    if (failure != null) throw failure!;
    emit(null);
  }
}

Future<void> enterCredentials(
  WidgetTester tester, {
  String email = 'resident@example.com',
  String password = ' secret1 ',
}) async {
  await tester.enterText(find.byKey(const Key('auth-email')), email);
  await tester.enterText(find.byKey(const Key('auth-password')), password);
}

Future<void> submit(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('auth-submit')));
  await tester.tap(find.byKey(const Key('auth-submit')));
  await tester.pumpAndSettle();
}

void main() {
  late FakeAuth auth;
  setUp(() {
    auth = FakeAuth();
  });
  tearDown(() async {
    await auth.events.close();
  });

  testWidgets('invalid input never reaches authentication', (tester) async {
    await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
    await tester.pumpAndSettle();
    await submit(tester);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(auth.signInCalls, 0);

    await tester.ensureVisible(find.byKey(const Key('auth-switch')));
    await tester.tap(find.byKey(const Key('auth-switch')));
    await tester.pumpAndSettle();
    await enterCredentials(tester, password: '123');
    await tester.enterText(
      find.byKey(const Key('auth-confirmation')),
      'different',
    );
    await submit(tester);
    expect(find.text('Use at least 6 characters.'), findsOneWidget);
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(auth.registerCalls, 0);
  });

  testWidgets('registration opens resident app after auth succeeds', (
    tester,
  ) async {
    await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-switch')));
    await tester.pumpAndSettle();
    await enterCredentials(tester, email: '  resident@example.com  ');
    await tester.enterText(
      find.byKey(const Key('auth-confirmation')),
      ' secret1 ',
    );
    await submit(tester);
    expect(auth.registerCalls, 1);
    expect(auth.submittedEmail, 'resident@example.com');
    expect(auth.submittedPassword, ' secret1 ');
    expect(
      find.textContaining('Signed in as resident@example.com'),
      findsOneWidget,
    );
    expect(find.textContaining('practice only'), findsOneWidget);
    expect(find.text('My pickups'), findsOneWidget);
  });

  testWidgets('failed sign-in stays on form and can be retried', (
    tester,
  ) async {
    auth.failure = const AuthFailure(
      'Check your email and password and try again.',
    );
    await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
    await tester.pumpAndSettle();
    await enterCredentials(tester);
    await submit(tester);
    expect(
      find.text('Check your email and password and try again.'),
      findsOneWidget,
    );
    expect(find.text('My pickups'), findsNothing);
    auth.failure = null;
    await submit(tester);
    expect(auth.signInCalls, 2);
    expect(find.text('My pickups'), findsOneWidget);
  });

  testWidgets('pending sign-in cannot be sent twice', (tester) async {
    auth.pending = Completer<void>();
    await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
    await tester.pumpAndSettle();
    await enterCredentials(tester);
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('auth-submit')))
          .onPressed,
      isNull,
    );
    expect(
      tester.widget<TextButton>(find.byKey(const Key('auth-switch'))).onPressed,
      isNull,
    );
    expect(auth.signInCalls, 1);
    expect(find.text('My pickups'), findsNothing);
    auth.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('My pickups'), findsOneWidget);
  });

  testWidgets(
    'restored session opens resident app and sign-out returns to login',
    (tester) async {
      auth.user = const ResidentAccount(
        id: 'first',
        email: 'first@example.com',
      );
      await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Signed in as first@example.com'),
        findsOneWidget,
      );
      auth.failure = const AuthFailure('offline');
      await tester.tap(find.byKey(const Key('account-exit')));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign out. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('My pickups'), findsOneWidget);
      auth.failure = null;
      await tester.tap(find.byKey(const Key('account-exit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-email')), findsOneWidget);
      expect(find.text('My pickups'), findsNothing);
    },
  );

  testWidgets(
    'account changes discard requests and remove open private routes',
    (tester) async {
      auth.user = const ResidentAccount(
        id: 'first',
        email: 'first@example.com',
      );
      await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('hero-request')));
      await tester.tap(find.byKey(const Key('hero-request')));
      await tester.pumpAndSettle();
      final screen = tester.widget<RequestPickupScreen>(
        find.byType(RequestPickupScreen),
      );
      screen.store.create(
        materials: {RecyclableMaterial.paper},
        bags: 1,
        address: 'Private test address',
        preferredDate: DateTime.now(),
      );
      await tester.enterText(
        find.byKey(const Key('pickup-address')),
        'Unsubmitted private address',
      );

      auth.emit(null);
      await tester.pumpAndSettle();
      expect(find.byType(RequestPickupScreen), findsNothing);
      expect(find.text('Unsubmitted private address'), findsNothing);
      await enterCredentials(tester, email: 'second@example.com');
      await submit(tester);
      await tester.tap(find.text('My pickups'));
      await tester.pumpAndSettle();
      expect(find.text('Your first pickup starts here'), findsOneWidget);
      expect(find.text('WW-0001'), findsNothing);
      expect(find.textContaining('first@example.com'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('guest can explore practice mode and return to sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Explore in practice mode'));
    await tester.tap(find.text('Explore in practice mode'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No real pickup is booked'), findsOneWidget);
    expect(auth.signInCalls, 0);
    await tester.tap(find.byKey(const Key('account-exit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-email')), findsOneWidget);
  });

  for (final size in [const Size(320, 720), const Size(1440, 960)]) {
    testWidgets('login and registration fit ${size.width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ResidentAccess(auth: auth, showWelcome: false));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('auth-switch')));
      await tester.tap(find.byKey(const Key('auth-switch')));
      await tester.pumpAndSettle();
      await submit(tester);
      expect(tester.takeException(), isNull);
      expect(auth.registerCalls, 0);
    });
  }

  test('auth failures give safe and useful messages', () {
    expect(
      authErrorMessage('wrong-password'),
      authErrorMessage('user-not-found'),
    );
    expect(
      authErrorMessage('invalid-credential'),
      contains('email and password'),
    );
    expect(authErrorMessage('network-request-failed'), contains('internet'));
    expect(
      authErrorMessage('operation-not-allowed'),
      contains('practice mode'),
    );
    expect(
      authErrorMessage('internal-secret-detail'),
      isNot(contains('internal-secret-detail')),
    );
  });
}
