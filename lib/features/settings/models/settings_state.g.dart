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
      studentStatus: json['studentStatus'] as String? ?? "Student",
    );

Map<String, dynamic> _$SettingsStateToJson(_SettingsState instance) =>
    <String, dynamic>{
      'themeMode': _$ThemeModeEnumMap[instance.themeMode]!,
      'dailyRemindersEnabled': instance.dailyRemindersEnabled,
      'dailyReminderTime': instance.dailyReminderTime,
      'dailyGoalMinutes': instance.dailyGoalMinutes,
      'studentStatus': instance.studentStatus,
    };

const _$ThemeModeEnumMap = {
  ThemeMode.system: 'system',
  ThemeMode.light: 'light',
  ThemeMode.dark: 'dark',
};
