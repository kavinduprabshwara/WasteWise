import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/firebase_startup.dart';

void main() {
  testWidgets('initialization finishes before the resident app opens', (
    tester,
  ) async {
    final ready = Completer<void>();
    await tester.pumpWidget(FirebaseStartup(initialize: () => ready.future));
    expect(find.text('Opening WasteWise'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('My pickups'), findsNothing);

    ready.complete();
    await tester.pumpAndSettle();
    expect(find.text('My pickups'), findsOneWidget);
    expect(find.textContaining('No real pickup is booked'), findsOneWidget);
  });

  testWidgets('a failed connection can be retried successfully', (
    tester,
  ) async {
    var attempts = 0;
    final retried = Completer<void>();
    Future<void> initialize() async {
      attempts++;
      if (attempts == 1) throw StateError('test connection failure');
      await retried.future;
    }

    await tester.pumpWidget(FirebaseStartup(initialize: initialize));
    await tester.pumpAndSettle();
    expect(find.text('Unable to connect'), findsOneWidget);
    expect(find.textContaining('test connection failure'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Opening WasteWise'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    retried.complete();
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('My pickups'), findsOneWidget);
  });

  testWidgets('connection failure still allows the honest practice demo', (
    tester,
  ) async {
    await tester.pumpWidget(
      FirebaseStartup(
        initialize: () => Future<void>.error(StateError('offline')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue in practice mode'));
    await tester.pumpAndSettle();
    expect(find.text('My pickups'), findsOneWidget);
    expect(find.textContaining('Requests reset'), findsOneWidget);
    expect(find.text('Unable to connect'), findsNothing);
  });
}
