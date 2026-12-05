import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wastewise/preferences.dart';
import 'package:wastewise/resident_access.dart';
import 'package:wastewise/screens/settings_screen.dart';
import 'package:wastewise/services/resident_auth.dart';
import 'package:wastewise/theme.dart';
import 'package:wastewise/widgets/common.dart';

class SignedOutAuth implements ResidentAuth {
  @override
  Stream<ResidentAccount?> authStateChanges() => Stream.value(null);
  @override
  Future<void> signIn(String email, String password) async {}
  @override
  Future<void> register(String email, String password) async {}
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async {}
}

void main() {
  for (final size in [const Size(320, 720), const Size(1440, 960)]) {
    testWidgets('welcome precedes login and fits ${size.width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        PreferencesScope(
          preferences: AppPreferences(),
          child: ResidentAccess(auth: SignedOutAuth()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Get started'), findsOneWidget);
      expect(find.byKey(const Key('auth-email')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('get-started')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-email')), findsOneWidget);
      expect(find.text('Get started'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'resident registration opens privacy without creating an account',
    (tester) async {
      await tester.pumpWidget(
        PreferencesScope(
          preferences: AppPreferences(),
          child: ResidentAccess(auth: SignedOutAuth()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('get-started')));
      await tester.pumpAndSettle();
      final register = find.byKey(const Key('auth-switch'));
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();
      final privacy = find.text('Privacy and data');
      await tester.ensureVisible(privacy);
      await tester.tap(privacy);
      await tester.pumpAndSettle();
      expect(find.text('How WasteWise uses your data'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-confirmation')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('settings toggle changes appearance and persists after reload', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'dark_mode': false});
    final settings = await AppPreferences.load();
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      PreferencesScope(
        preferences: settings,
        child: Builder(
          builder: (context) => MaterialApp(
            theme: buildTheme(),
            darkTheme: buildTheme(dark: true),
            themeMode: PreferencesScope.modeOf(context),
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.light,
    );
    await tester.tap(find.byKey(const Key('dark-mode-switch')));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.dark,
    );
    expect(settings.mode, ThemeMode.dark);
    final restored = await AppPreferences.load();
    addTearDown(restored.dispose);
    expect(restored.mode, ThemeMode.dark);
    final privacy = find.text('Privacy and data');
    await tester.ensureVisible(privacy);
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(find.text('How WasteWise uses your data'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('dark surfaces and fixed pastel panels keep contrasting text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(dark: true),
        home: const Scaffold(
          body: Column(
            children: [
              Surface(child: Text('Dark panel')),
              Surface(color: Palette.mint, child: Text('Pastel panel')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final darkStyle = DefaultTextStyle.of(
      tester.element(find.text('Dark panel')),
    ).style.color!;
    final pastelStyle = DefaultTextStyle.of(
      tester.element(find.text('Pastel panel')),
    ).style.color!;
    expect(darkStyle.computeLuminance(), greaterThan(0.5));
    expect(pastelStyle.computeLuminance(), lessThan(0.1));
    expect(tester.takeException(), isNull);
  });
}
