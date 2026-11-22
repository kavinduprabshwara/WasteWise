import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences extends ChangeNotifier {
  AppPreferences({SharedPreferences? storage}) : _storage = storage {
    final dark = storage?.getBool('dark_mode');
    _mode = dark == null
        ? ThemeMode.system
        : dark
        ? ThemeMode.dark
        : ThemeMode.light;
  }
  final SharedPreferences? _storage;
  late ThemeMode _mode;
  ThemeMode get mode => _mode;
  static Future<AppPreferences> load() async {
    try {
      return AppPreferences(storage: await SharedPreferences.getInstance());
    } catch (error) {
      debugPrint("Appearance preference unavailable: $error");
      return AppPreferences();
    }
  }

  Future<void> setDark(bool enabled) async {
    _mode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    if (_storage != null) await _storage.setBool('dark_mode', enabled);
  }
}

class PreferencesScope extends InheritedNotifier<AppPreferences> {
  const PreferencesScope({
    super.key,
    required AppPreferences preferences,
    required super.child,
  }) : super(notifier: preferences);
  static AppPreferences? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PreferencesScope>()?.notifier;
  static ThemeMode modeOf(BuildContext context) =>
      maybeOf(context)?.mode ?? ThemeMode.system;
}
