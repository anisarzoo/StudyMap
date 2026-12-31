import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'settings_state.freezed.dart';
part 'settings_state.g.dart';

@freezed
abstract class SettingsState with _$SettingsState {
  const factory SettingsState({
    @Default(ThemeMode.system) ThemeMode themeMode,
    @Default(true) bool dailyRemindersEnabled,
    @Default("09:00") String dailyReminderTime,
    @Default(120) int dailyGoalMinutes,
    @Default('') String displayName,
    @Default("Student") String studentStatus,
    @Default(false) bool hasCompletedOnboarding,
    @Default(true) bool autoBackupEnabled,
    String? lastTopicId,
    String? lastActivityName,
    int? lastDurationSeconds,
    @Default(false) bool pomodoroMode,
    @Default(25) int pomodoroWorkMinutes,
    @Default(5) int pomodoroBreakMinutes,
    @Default(15) int pomodoroLongBreakMinutes,
  }) = _SettingsState;

  factory SettingsState.fromJson(Map<String, dynamic> json) =>
      _$SettingsStateFromJson(json);
}
