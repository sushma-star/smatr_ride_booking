import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constant.dart';
import '../models/ride_type.dart';
import '../models/saved_place.dart';
import '../models/trip_model.dart';

class StorageService {
  static const String _tripsKey = 'smart_ride_trips_v2';
  static const String _budgetLimitsKey = 'smart_ride_budget_limits_v2';
  static const String _themeModeKey = 'smart_ride_theme_mode_v2';
  static const String _savedPlacesKey = 'smart_ride_saved_places_v2';

  static SharedPreferences? _prefs;

  static Future<void> init([SharedPreferences? instance]) async {
    _prefs = instance ?? await SharedPreferences.getInstance();
  }

  static SharedPreferences? get _store => _prefs;

  // Trips
  static List<Trip> loadTrips() {
    final raw = _store?.getString(_tripsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(Trip.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveTrips(List<Trip> trips) async {
    final encoded = jsonEncode(trips.map((t) => t.toJson()).toList());
    await _store?.setString(_tripsKey, encoded);
  }

  // Budget Limits
  static Map<RideType, double> loadBudgetLimits() {
    final defaults = Map<RideType, double>.from(AppConstants.defaultBudgetLimits);
    final raw = _store?.getString(_budgetLimitsKey);
    if (raw == null || raw.isEmpty) return defaults;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      for (final type in RideType.values) {
        final v = map[type.name];
        if (v is num && v >= 0) {
          defaults[type] = v.toDouble();
        }
      }
    } catch (_) {
      // Ignore corrupt values and return defaults.
    }
    return defaults;
  }

  static Future<void> saveBudgetLimits(Map<RideType, double> limits) async {
    final map = {for (final e in limits.entries) e.key.name: e.value};
    await _store?.setString(_budgetLimitsKey, jsonEncode(map));
  }

  // Theme Mode
  static String loadThemeMode() {
    return _store?.getString(_themeModeKey) ?? 'light';
  }

  static Future<void> saveThemeMode(String mode) async {
    await _store?.setString(_themeModeKey, mode);
  }

  // Saved Places
  static List<SavedPlace> loadSavedPlaces() {
    final raw = _store?.getString(_savedPlacesKey);
    if (raw == null || raw.isEmpty) {
      return List<SavedPlace>.from(AppConstants.defaultSavedPlaces);
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(SavedPlace.fromJson)
          .toList();
      return parsed.isEmpty
          ? List<SavedPlace>.from(AppConstants.defaultSavedPlaces)
          : parsed;
    } catch (_) {
      return List<SavedPlace>.from(AppConstants.defaultSavedPlaces);
    }
  }

  static Future<void> saveSavedPlaces(List<SavedPlace> places) async {
    final encoded = jsonEncode(places.map((p) => p.toJson()).toList());
    await _store?.setString(_savedPlacesKey, encoded);
  }
}
