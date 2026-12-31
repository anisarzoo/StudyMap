// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SettingsState _$SettingsStateFromJson(Map<String, dynamic> json) =>
    _SettingsState(
      themeMode:
          $enumDecodeNullable(_$ThemeModeEnumMap, json['themeMode']) ??
          ThemeMode.system,
      dailyRemindersEnabled: json['dailyRemindersEnabled'] as bool? ?? true,
      dailyReminderTime: json['dailyReminderTime'] as String? ?? "09:00",
      dailyGoalMinutes: (json['dailyGoalMinutes'] as num?)?.toInt() ?? 120,
      displayName: json['displayName'] as String? ?? '',
      studentStatus: json['studentStatus'] as String? ?? "Student",
      hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
      autoBackupEnabled: json['autoBackupEnabled'] as bool? ?? true,
      lastTopicId: json['lastTopicId'] as String?,
      lastActivityName: json['lastActivityName'] as String?,
      lastDurationSeconds: (json['lastDurationSeconds'] as num?)?.toInt(),
      pomodoroMode: json['pomodoroMode'] as bool? ?? false,
      pomodoroWorkMinutes: (json['pomodoroWorkMinutes'] as num?)?.toInt() ?? 25,
      pomodoroBreakMinutes:
          (json['pomodoroBreakMinutes'] as num?)?.toInt() ?? 5,
      pomodoroLongBreakMinutes:
          (json['pomodoroLongBreakMinutes'] as num?)?.toInt() ?? 15,
    );

Map<String, dynamic> _$SettingsStateToJson(_SettingsState instance) =>
    <String, dynamic>{
      'themeMode': _$ThemeModeEnumMap[instance.themeMode]!,
      'dailyRemindersEnabled': instance.dailyRemindersEnabled,
      'dailyReminderTime': instance.dailyReminderTime,
      'dailyGoalMinutes': instance.dailyGoalMinutes,
      'displayName': instance.displayName,
      'studentStatus': instance.studentStatus,
      'hasCompletedOnboarding': instance.hasCompletedOnboarding,
      'autoBackupEnabled': instance.autoBackupEnabled,
      'lastTopicId': instance.lastTopicId,
      'lastActivityName': instance.lastActivityName,
      'lastDurationSeconds': instance.lastDurationSeconds,
      'pomodoroMode': instance.pomodoroMode,
      'pomodoroWorkMinutes': instance.pomodoroWorkMinutes,
      'pomodoroBreakMinutes': instance.pomodoroBreakMinutes,
      'pomodoroLongBreakMinutes': instance.pomodoroLongBreakMinutes,
    };

const _$ThemeModeEnumMap = {
  ThemeMode.system: 'system',
  ThemeMode.light: 'light',
  ThemeMode.dark: 'dark',
};
