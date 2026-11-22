import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/app.dart';
import 'package:wastewise/data/pickup_store.dart';
import 'package:wastewise/screens/pickup_detail_screen.dart';

void main() {
  testWidgets('a resident creates a request and sees its unconfirmed status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = PickupStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(WasteWiseApp(store: store));
    await tester.ensureVisible(find.byKey(const Key('hero-request')));
    await tester.tap(find.byKey(const Key('hero-request')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choose-paper')));
    await tester.ensureVisible(find.byKey(const Key('pickup-address')));
    await tester.enterText(
      find.byKey(const Key('pickup-address')),
      '12 Garden Road, Galle',
    );
    await tester.ensureVisible(find.byKey(const Key('preferred-date')));
    await tester.tap(find.byKey(const Key('preferred-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('submit-request')));
    await tester.tap(find.byKey(const Key('submit-request')));
    await tester.pumpAndSettle();
    expect(store.requests, hasLength(1));
    expect(find.text('WW-0001'), findsOneWidget);
    await tester.tap(find.text('View request'));
    await tester.pumpAndSettle();
    expect(find.byType(PickupDetailScreen), findsOneWidget);
    expect(find.textContaining('not a confirmed booking'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing fields cannot create a pickup request', (tester) async {
    final store = PickupStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(WasteWiseApp(store: store));
    await tester.ensureVisible(find.byKey(const Key('hero-request')));
    await tester.tap(find.byKey(const Key('hero-request')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('submit-request')));
    await tester.tap(find.byKey(const Key('submit-request')));
    await tester.pumpAndSettle();
    expect(store.requests, isEmpty);
    expect(find.text('Choose at least one material.'), findsOneWidget);
    expect(find.text('Enter your pickup address.'), findsOneWidget);
    expect(find.text('Choose your preferred date.'), findsOneWidget);
  });

  for (final size in [const Size(320, 720), const Size(1440, 960)]) {
    testWidgets('overview and navigation fit ${size.width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const WasteWiseApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('My pickups'));
      await tester.pumpAndSettle();
      expect(find.text('Your first pickup starts here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
