import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/settings_state.dart';

// Provides the SharedPreferences instance
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main');
});

// Provides the SettingsService
final settingsServiceProvider = Provider<SettingsService>((ref) {
  return SettingsService(ref.watch(sharedPreferencesProvider));
});

// The main Settings Notifier
final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});

class SettingsService {
  final SharedPreferences _prefs;
  static const _key = 'settings_state';

  SettingsService(this._prefs);

  SettingsState loadSettings() {
    final jsonString = _prefs.getString(_key);
    if (jsonString != null) {
      try {
        return SettingsState.fromJson(jsonDecode(jsonString));
      } catch (e) {
        // Fallback to default if there is a parsing error
        return const SettingsState();
      }
    }
    return const SettingsState();
  }

  Future<void> saveSettings(SettingsState state) async {
    await _prefs.setString(_key, jsonEncode(state.toJson()));
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  late final SettingsService _service;

  @override
  SettingsState build() {
    _service = ref.watch(settingsServiceProvider);
    return _service.loadSettings();
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _service.saveSettings(state);
  }

  Future<void> updateDailyRemindersEnabled(bool enabled) async {
    state = state.copyWith(dailyRemindersEnabled: enabled);
    await _service.saveSettings(state);
  }

  Future<void> updateDailyReminderTime(String time) async {
    state = state.copyWith(dailyReminderTime: time);
    await _service.saveSettings(state);
  }

  Future<void> updateDailyGoalMinutes(int minutes) async {
    state = state.copyWith(dailyGoalMinutes: minutes);
    await _service.saveSettings(state);
  }

  Future<void> updateStudentStatus(String status) async {
    state = state.copyWith(studentStatus: status);
    await _service.saveSettings(state);
  }
}
