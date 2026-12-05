import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/collection.dart';
import 'services/pickup_navigation.dart';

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
  final _collectorBases = <String, LatLng>{};
  late ThemeMode _mode;
  ThemeMode get mode => _mode;

  LatLng? collectorBase(String collectorId) {
    final cached = _collectorBases[collectorId];
    if (cached != null) return cached;
    final coordinates = _storage
        ?.getString('collector_base_$collectorId')
        ?.split(',');
    if (coordinates?.length != 2) return null;
    return pickupPoint(
      double.tryParse(coordinates!.first),
      double.tryParse(coordinates.last),
    );
  }

  Future<void> setCollectorBase(String collectorId, LatLng point) async {
    final saved = await _storage?.setString(
      'collector_base_$collectorId',
      '${point.latitude},${point.longitude}',
    );
    if (saved == false) {
      throw const WorkflowFailure(
        'Unable to save the collector base. Try again.',
      );
    }
    _collectorBases[collectorId] = point;
    notifyListeners();
  }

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
