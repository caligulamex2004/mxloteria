import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_settings.dart';

/// Persistence contract for user [GameSettings] and locally cached verified
/// IAP entitlements (enabling offline access to purchased decks).
abstract interface class SettingsStorage {
  Future<GameSettings?> loadSettings();
  Future<void> saveSettings(GameSettings settings);

  Future<Set<String>> loadCachedEntitlements();
  Future<void> saveCachedEntitlements(Set<String> entitlements);

  Future<bool> loadHasSeenOnboarding();
  Future<void> saveHasSeenOnboarding(bool seen);
}

/// Production [SettingsStorage] backed by [SharedPreferences].
class SharedPreferencesSettingsStorage implements SettingsStorage {
  const SharedPreferencesSettingsStorage();

  static const String _settingsKey = 'mxloteria.game_settings.v1';
  static const String _entitlementsKey = 'mxloteria.cached_entitlements.v1';
  static const String _onboardingKey = 'mxloteria.has_seen_onboarding.v1';

  @override
  Future<GameSettings?> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return GameSettings.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupted persisted preferences and fall back to defaults.
    }
    return null;
  }

  @override
  Future<void> saveSettings(GameSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  @override
  Future<Set<String>> loadCachedEntitlements() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_entitlementsKey);
    if (stored == null) {
      return const <String>{};
    }
    return Set<String>.unmodifiable(stored);
  }

  @override
  Future<void> saveCachedEntitlements(Set<String> entitlements) async {
    final prefs = await SharedPreferences.getInstance();
    final sorted = entitlements.toList()..sort();
    await prefs.setStringList(_entitlementsKey, sorted);
  }

  @override
  Future<bool> loadHasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  @override
  Future<void> saveHasSeenOnboarding(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, seen);
  }
}

/// Fast in-memory [SettingsStorage] for deterministic unit and widget tests.
class InMemorySettingsStorage implements SettingsStorage {
  InMemorySettingsStorage({
    GameSettings? initialSettings,
    Set<String> initialEntitlements = const <String>{},
    bool initialHasSeenOnboarding = true,
  })  : _settings = initialSettings,
        _entitlements = Set<String>.of(initialEntitlements),
        _hasSeenOnboarding = initialHasSeenOnboarding;

  GameSettings? _settings;
  Set<String> _entitlements;
  bool _hasSeenOnboarding;

  @override
  Future<GameSettings?> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(GameSettings settings) async {
    _settings = settings;
  }

  @override
  Future<Set<String>> loadCachedEntitlements() async =>
      Set<String>.unmodifiable(_entitlements);

  @override
  Future<void> saveCachedEntitlements(Set<String> entitlements) async {
    _entitlements = Set<String>.of(entitlements);
  }

  @override
  Future<bool> loadHasSeenOnboarding() async => _hasSeenOnboarding;

  @override
  Future<void> saveHasSeenOnboarding(bool seen) async {
    _hasSeenOnboarding = seen;
  }
}
