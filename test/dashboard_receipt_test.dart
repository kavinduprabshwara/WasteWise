import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/models/collection.dart';
import 'package:wastewise/screens/connected_home.dart';
import 'package:wastewise/screens/collection_detail_screen.dart';
import 'package:wastewise/screens/receipt_screen.dart';
import 'package:wastewise/theme.dart';
import 'package:wastewise/widgets/cloud_widgets.dart';
import 'package:wastewise/widgets/dashboard_overview.dart';
import 'package:wastewise/widgets/pickup_progress.dart';
import 'cloud_workflow_test.dart' show FakeRepository, profile;

List<CollectionRequest> samplePickups() {
  final data =
      jsonDecode(File('docs/testing/sample_pickups.json').readAsStringSync())
          as Map<String, dynamic>;
  final today = DateTime(2026, 11, 22);
  Timestamp day(int offset) =>
      Timestamp.fromDate(today.add(Duration(days: offset)));
  return (data['pickups'] as List).map((row) {
    final item = Map<String, dynamic>.from(row as Map);
    return CollectionRequest(item['id'] as String, {
      ...item,
      'phone': '',
      'latitude': null,
      'longitude': null,
      'preferredDate': day(item['preferredDayOffset'] as int),
      'confirmedDate': item['confirmedDayOffset'] == null
          ? null
          : day(item['confirmedDayOffset'] as int),
      'createdAt': day(-3),
      'updatedAt': day(0),
      'collectedAt': ['collected', 'received'].contains(item['status'])
          ? day(-1)
          : null,
      'receivedAt': item['status'] == 'received' ? day(0) : null,
      'notes': '',
      'photo': '',
    });
  }).toList();
}

void main() {
  testWidgets('sample data summary counts only measured centre receipts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ReportsPanel(requests: samplePickups())),
      ),
    );
    await tester.pumpAndSettle();
    for (final text in ['7.75', '2.50', '1.25', '4.00']) {
      expect(find.text(text), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  for (final role in UserRole.values) {
    testWidgets(
      '${role.name} queue contains only actionable sample requests in dark mobile view',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(dark: true),
            home: Scaffold(
              body: DashboardOverview(
                user: profile(role),
                requests: samplePickups(),
                onOpen: (_) {},
                onFilter: (_) {},
                onNavigate: (_) {},
                onNewRequest: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final queue = tester
            .widgetList<CollectionCard>(find.byType(CollectionCard))
            .map((w) => w.request.status)
            .toList();
        expect(queue, isNotEmpty);
        switch (role) {
          case UserRole.coordinator:
            expect(queue.first, 'missed');
            expect(
              queue.every(
                (s) => ['missed', 'requested', 'collected'].contains(s),
              ),
              isTrue,
            );
          case UserRole.collector:
            expect(queue.every((s) => s == 'scheduled'), isTrue);
          case UserRole.centre:
            expect(queue.every((s) => s == 'collected'), isTrue);
          case UserRole.resident:
            expect(queue.contains('received'), isFalse);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'dashboard missed count opens the missed filter and clears other requests',
    (tester) async {
      final repo = FakeRepository()..rows.addAll(samplePickups());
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
      final action = find.byKey(const Key('dashboard-status-missed'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('1 matching requests'), findsOneWidget);
      expect(find.text('WW-SAMPLE06'), findsOneWidget);
      expect(find.text('WW-SAMPLE01'), findsNothing);
      expect(find.textContaining('Last scheduled:'), findsOneWidget);
      expect(find.textContaining('Confirmed:'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('centre shortcut opens reports', (tester) async {
    final repo = FakeRepository()..rows.addAll(samplePickups());
    await tester.pumpWidget(
      MaterialApp(
        home: ConnectedHome(
          repository: repo,
          user: profile(UserRole.centre),
          onExit: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final action = find.text('View reports');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Collection summary'), findsOneWidget);
    expect(find.text('7.75'), findsOneWidget);
  });

  testWidgets('missed progress does not mark collection or receipt complete', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PickupProgress(
            request: samplePickups().firstWhere((r) => r.status == 'missed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Waiting for coordinator rescheduling.'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(2));
    expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'received detail opens measured receipt and copies exact kilograms',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final received = samplePickups().firstWhere((r) => r.id == 'sample09');
      final repo = FakeRepository()..rows.add(received);
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(dark: true),
          home: CollectionDetailScreen(
            repository: repo,
            user: profile(UserRole.resident),
            requestId: received.id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const Key('view-centre-receipt'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptScreen), findsOneWidget);
      expect(find.text('3.75 kg'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('copy-receipt')));
      await tester.tap(find.byKey(const Key('copy-receipt')));
      await tester.pumpAndSettle();
      expect(copied, contains('Plastic: 2.50 kg'));
      expect(copied, contains('Paper: 1.25 kg'));
      expect(copied, contains('Total measured weight: 3.75 kg'));
      expect(copied, isNot(contains('bags')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unreceived pickup cannot show or copy a receipt', (
    tester,
  ) async {
    final pending = samplePickups().first;
    expect(() => receiptSummary(pending), throwsA(isA<WorkflowFailure>()));
    await tester.pumpWidget(MaterialApp(home: ReceiptScreen(request: pending)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('copy-receipt')), findsNothing);
  });
}
