// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'settings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SettingsState {

 ThemeMode get themeMode; bool get dailyRemindersEnabled; String get dailyReminderTime; int get dailyGoalMinutes; String get displayName; String get studentStatus; bool get hasCompletedOnboarding; bool get autoBackupEnabled; String? get lastTopicId; String? get lastActivityName; int? get lastDurationSeconds; bool get pomodoroMode; int get pomodoroWorkMinutes; int get pomodoroBreakMinutes; int get pomodoroLongBreakMinutes;
/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SettingsStateCopyWith<SettingsState> get copyWith => _$SettingsStateCopyWithImpl<SettingsState>(this as SettingsState, _$identity);

  /// Serializes this SettingsState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SettingsState&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.dailyRemindersEnabled, dailyRemindersEnabled) || other.dailyRemindersEnabled == dailyRemindersEnabled)&&(identical(other.dailyReminderTime, dailyReminderTime) || other.dailyReminderTime == dailyReminderTime)&&(identical(other.dailyGoalMinutes, dailyGoalMinutes) || other.dailyGoalMinutes == dailyGoalMinutes)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.studentStatus, studentStatus) || other.studentStatus == studentStatus)&&(identical(other.hasCompletedOnboarding, hasCompletedOnboarding) || other.hasCompletedOnboarding == hasCompletedOnboarding)&&(identical(other.autoBackupEnabled, autoBackupEnabled) || other.autoBackupEnabled == autoBackupEnabled)&&(identical(other.lastTopicId, lastTopicId) || other.lastTopicId == lastTopicId)&&(identical(other.lastActivityName, lastActivityName) || other.lastActivityName == lastActivityName)&&(identical(other.lastDurationSeconds, lastDurationSeconds) || other.lastDurationSeconds == lastDurationSeconds)&&(identical(other.pomodoroMode, pomodoroMode) || other.pomodoroMode == pomodoroMode)&&(identical(other.pomodoroWorkMinutes, pomodoroWorkMinutes) || other.pomodoroWorkMinutes == pomodoroWorkMinutes)&&(identical(other.pomodoroBreakMinutes, pomodoroBreakMinutes) || other.pomodoroBreakMinutes == pomodoroBreakMinutes)&&(identical(other.pomodoroLongBreakMinutes, pomodoroLongBreakMinutes) || other.pomodoroLongBreakMinutes == pomodoroLongBreakMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,themeMode,dailyRemindersEnabled,dailyReminderTime,dailyGoalMinutes,displayName,studentStatus,hasCompletedOnboarding,autoBackupEnabled,lastTopicId,lastActivityName,lastDurationSeconds,pomodoroMode,pomodoroWorkMinutes,pomodoroBreakMinutes,pomodoroLongBreakMinutes);

@override
String toString() {
  return 'SettingsState(themeMode: $themeMode, dailyRemindersEnabled: $dailyRemindersEnabled, dailyReminderTime: $dailyReminderTime, dailyGoalMinutes: $dailyGoalMinutes, displayName: $displayName, studentStatus: $studentStatus, hasCompletedOnboarding: $hasCompletedOnboarding, autoBackupEnabled: $autoBackupEnabled, lastTopicId: $lastTopicId, lastActivityName: $lastActivityName, lastDurationSeconds: $lastDurationSeconds, pomodoroMode: $pomodoroMode, pomodoroWorkMinutes: $pomodoroWorkMinutes, pomodoroBreakMinutes: $pomodoroBreakMinutes, pomodoroLongBreakMinutes: $pomodoroLongBreakMinutes)';
}


}

/// @nodoc
abstract mixin class $SettingsStateCopyWith<$Res>  {
  factory $SettingsStateCopyWith(SettingsState value, $Res Function(SettingsState) _then) = _$SettingsStateCopyWithImpl;
@useResult
$Res call({
 ThemeMode themeMode, bool dailyRemindersEnabled, String dailyReminderTime, int dailyGoalMinutes, String displayName, String studentStatus, bool hasCompletedOnboarding, bool autoBackupEnabled, String? lastTopicId, String? lastActivityName, int? lastDurationSeconds, bool pomodoroMode, int pomodoroWorkMinutes, int pomodoroBreakMinutes, int pomodoroLongBreakMinutes
});




}
/// @nodoc
class _$SettingsStateCopyWithImpl<$Res>
    implements $SettingsStateCopyWith<$Res> {
  _$SettingsStateCopyWithImpl(this._self, this._then);

  final SettingsState _self;
  final $Res Function(SettingsState) _then;

/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? themeMode = null,Object? dailyRemindersEnabled = null,Object? dailyReminderTime = null,Object? dailyGoalMinutes = null,Object? displayName = null,Object? studentStatus = null,Object? hasCompletedOnboarding = null,Object? autoBackupEnabled = null,Object? lastTopicId = freezed,Object? lastActivityName = freezed,Object? lastDurationSeconds = freezed,Object? pomodoroMode = null,Object? pomodoroWorkMinutes = null,Object? pomodoroBreakMinutes = null,Object? pomodoroLongBreakMinutes = null,}) {
  return _then(SettingsState(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as ThemeMode,dailyRemindersEnabled: null == dailyRemindersEnabled ? _self.dailyRemindersEnabled : dailyRemindersEnabled // ignore: cast_nullable_to_non_nullable
as bool,dailyReminderTime: null == dailyReminderTime ? _self.dailyReminderTime : dailyReminderTime // ignore: cast_nullable_to_non_nullable
as String,dailyGoalMinutes: null == dailyGoalMinutes ? _self.dailyGoalMinutes : dailyGoalMinutes // ignore: cast_nullable_to_non_nullable
as int,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,studentStatus: null == studentStatus ? _self.studentStatus : studentStatus // ignore: cast_nullable_to_non_nullable
as String,hasCompletedOnboarding: null == hasCompletedOnboarding ? _self.hasCompletedOnboarding : hasCompletedOnboarding // ignore: cast_nullable_to_non_nullable
as bool,autoBackupEnabled: null == autoBackupEnabled ? _self.autoBackupEnabled : autoBackupEnabled // ignore: cast_nullable_to_non_nullable
as bool,lastTopicId: freezed == lastTopicId ? _self.lastTopicId : lastTopicId // ignore: cast_nullable_to_non_nullable
as String?,lastActivityName: freezed == lastActivityName ? _self.lastActivityName : lastActivityName // ignore: cast_nullable_to_non_nullable
as String?,lastDurationSeconds: freezed == lastDurationSeconds ? _self.lastDurationSeconds : lastDurationSeconds // ignore: cast_nullable_to_non_nullable
as int?,pomodoroMode: null == pomodoroMode ? _self.pomodoroMode : pomodoroMode // ignore: cast_nullable_to_non_nullable
as bool,pomodoroWorkMinutes: null == pomodoroWorkMinutes ? _self.pomodoroWorkMinutes : pomodoroWorkMinutes // ignore: cast_nullable_to_non_nullable
as int,pomodoroBreakMinutes: null == pomodoroBreakMinutes ? _self.pomodoroBreakMinutes : pomodoroBreakMinutes // ignore: cast_nullable_to_non_nullable
as int,pomodoroLongBreakMinutes: null == pomodoroLongBreakMinutes ? _self.pomodoroLongBreakMinutes : pomodoroLongBreakMinutes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [SettingsState].
extension SettingsStatePatterns on SettingsState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SettingsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SettingsState value)  $default,){
final _that = this;
switch (_that) {
case _SettingsState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SettingsState value)?  $default,){
final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ThemeMode themeMode,  bool dailyRemindersEnabled,  String dailyReminderTime,  int dailyGoalMinutes,  String displayName,  String studentStatus,  bool hasCompletedOnboarding,  bool autoBackupEnabled,  String? lastTopicId,  String? lastActivityName,  int? lastDurationSeconds,  bool pomodoroMode,  int pomodoroWorkMinutes,  int pomodoroBreakMinutes,  int pomodoroLongBreakMinutes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
return $default(_that.themeMode,_that.dailyRemindersEnabled,_that.dailyReminderTime,_that.dailyGoalMinutes,_that.displayName,_that.studentStatus,_that.hasCompletedOnboarding,_that.autoBackupEnabled,_that.lastTopicId,_that.lastActivityName,_that.lastDurationSeconds,_that.pomodoroMode,_that.pomodoroWorkMinutes,_that.pomodoroBreakMinutes,_that.pomodoroLongBreakMinutes);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ThemeMode themeMode,  bool dailyRemindersEnabled,  String dailyReminderTime,  int dailyGoalMinutes,  String displayName,  String studentStatus,  bool hasCompletedOnboarding,  bool autoBackupEnabled,  String? lastTopicId,  String? lastActivityName,  int? lastDurationSeconds,  bool pomodoroMode,  int pomodoroWorkMinutes,  int pomodoroBreakMinutes,  int pomodoroLongBreakMinutes)  $default,) {final _that = this;
switch (_that) {
case _SettingsState():
return $default(_that.themeMode,_that.dailyRemindersEnabled,_that.dailyReminderTime,_that.dailyGoalMinutes,_that.displayName,_that.studentStatus,_that.hasCompletedOnboarding,_that.autoBackupEnabled,_that.lastTopicId,_that.lastActivityName,_that.lastDurationSeconds,_that.pomodoroMode,_that.pomodoroWorkMinutes,_that.pomodoroBreakMinutes,_that.pomodoroLongBreakMinutes);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ThemeMode themeMode,  bool dailyRemindersEnabled,  String dailyReminderTime,  int dailyGoalMinutes,  String displayName,  String studentStatus,  bool hasCompletedOnboarding,  bool autoBackupEnabled,  String? lastTopicId,  String? lastActivityName,  int? lastDurationSeconds,  bool pomodoroMode,  int pomodoroWorkMinutes,  int pomodoroBreakMinutes,  int pomodoroLongBreakMinutes)?  $default,) {final _that = this;
switch (_that) {
case _SettingsState() when $default != null:
return $default(_that.themeMode,_that.dailyRemindersEnabled,_that.dailyReminderTime,_that.dailyGoalMinutes,_that.displayName,_that.studentStatus,_that.hasCompletedOnboarding,_that.autoBackupEnabled,_that.lastTopicId,_that.lastActivityName,_that.lastDurationSeconds,_that.pomodoroMode,_that.pomodoroWorkMinutes,_that.pomodoroBreakMinutes,_that.pomodoroLongBreakMinutes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SettingsState implements SettingsState {
  const _SettingsState({this.themeMode = ThemeMode.system, this.dailyRemindersEnabled = true, this.dailyReminderTime = "09:00", this.dailyGoalMinutes = 120, this.displayName = '', this.studentStatus = "Student", this.hasCompletedOnboarding = false, this.autoBackupEnabled = true, this.lastTopicId, this.lastActivityName, this.lastDurationSeconds, this.pomodoroMode = false, this.pomodoroWorkMinutes = 25, this.pomodoroBreakMinutes = 5, this.pomodoroLongBreakMinutes = 15});
  factory _SettingsState.fromJson(Map<String, dynamic> json) => _$SettingsStateFromJson(json);

@override@JsonKey() final  ThemeMode themeMode;
@override@JsonKey() final  bool dailyRemindersEnabled;
@override@JsonKey() final  String dailyReminderTime;
@override@JsonKey() final  int dailyGoalMinutes;
@override@JsonKey() final  String displayName;
@override@JsonKey() final  String studentStatus;
@override@JsonKey() final  bool hasCompletedOnboarding;
@override@JsonKey() final  bool autoBackupEnabled;
@override final  String? lastTopicId;
@override final  String? lastActivityName;
@override final  int? lastDurationSeconds;
@override@JsonKey() final  bool pomodoroMode;
@override@JsonKey() final  int pomodoroWorkMinutes;
@override@JsonKey() final  int pomodoroBreakMinutes;
@override@JsonKey() final  int pomodoroLongBreakMinutes;

/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SettingsStateCopyWith<_SettingsState> get copyWith => __$SettingsStateCopyWithImpl<_SettingsState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SettingsStateToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SettingsState&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.dailyRemindersEnabled, dailyRemindersEnabled) || other.dailyRemindersEnabled == dailyRemindersEnabled)&&(identical(other.dailyReminderTime, dailyReminderTime) || other.dailyReminderTime == dailyReminderTime)&&(identical(other.dailyGoalMinutes, dailyGoalMinutes) || other.dailyGoalMinutes == dailyGoalMinutes)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.studentStatus, studentStatus) || other.studentStatus == studentStatus)&&(identical(other.hasCompletedOnboarding, hasCompletedOnboarding) || other.hasCompletedOnboarding == hasCompletedOnboarding)&&(identical(other.autoBackupEnabled, autoBackupEnabled) || other.autoBackupEnabled == autoBackupEnabled)&&(identical(other.lastTopicId, lastTopicId) || other.lastTopicId == lastTopicId)&&(identical(other.lastActivityName, lastActivityName) || other.lastActivityName == lastActivityName)&&(identical(other.lastDurationSeconds, lastDurationSeconds) || other.lastDurationSeconds == lastDurationSeconds)&&(identical(other.pomodoroMode, pomodoroMode) || other.pomodoroMode == pomodoroMode)&&(identical(other.pomodoroWorkMinutes, pomodoroWorkMinutes) || other.pomodoroWorkMinutes == pomodoroWorkMinutes)&&(identical(other.pomodoroBreakMinutes, pomodoroBreakMinutes) || other.pomodoroBreakMinutes == pomodoroBreakMinutes)&&(identical(other.pomodoroLongBreakMinutes, pomodoroLongBreakMinutes) || other.pomodoroLongBreakMinutes == pomodoroLongBreakMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,themeMode,dailyRemindersEnabled,dailyReminderTime,dailyGoalMinutes,displayName,studentStatus,hasCompletedOnboarding,autoBackupEnabled,lastTopicId,lastActivityName,lastDurationSeconds,pomodoroMode,pomodoroWorkMinutes,pomodoroBreakMinutes,pomodoroLongBreakMinutes);

@override
String toString() {
  return 'SettingsState(themeMode: $themeMode, dailyRemindersEnabled: $dailyRemindersEnabled, dailyReminderTime: $dailyReminderTime, dailyGoalMinutes: $dailyGoalMinutes, displayName: $displayName, studentStatus: $studentStatus, hasCompletedOnboarding: $hasCompletedOnboarding, autoBackupEnabled: $autoBackupEnabled, lastTopicId: $lastTopicId, lastActivityName: $lastActivityName, lastDurationSeconds: $lastDurationSeconds, pomodoroMode: $pomodoroMode, pomodoroWorkMinutes: $pomodoroWorkMinutes, pomodoroBreakMinutes: $pomodoroBreakMinutes, pomodoroLongBreakMinutes: $pomodoroLongBreakMinutes)';
}


}

/// @nodoc
abstract mixin class _$SettingsStateCopyWith<$Res> implements $SettingsStateCopyWith<$Res> {
  factory _$SettingsStateCopyWith(_SettingsState value, $Res Function(_SettingsState) _then) = __$SettingsStateCopyWithImpl;
@override @useResult
$Res call({
 ThemeMode themeMode, bool dailyRemindersEnabled, String dailyReminderTime, int dailyGoalMinutes, String displayName, String studentStatus, bool hasCompletedOnboarding, bool autoBackupEnabled, String? lastTopicId, String? lastActivityName, int? lastDurationSeconds, bool pomodoroMode, int pomodoroWorkMinutes, int pomodoroBreakMinutes, int pomodoroLongBreakMinutes
});




}
/// @nodoc
class __$SettingsStateCopyWithImpl<$Res>
    implements _$SettingsStateCopyWith<$Res> {
  __$SettingsStateCopyWithImpl(this._self, this._then);

  final _SettingsState _self;
  final $Res Function(_SettingsState) _then;

/// Create a copy of SettingsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? themeMode = null,Object? dailyRemindersEnabled = null,Object? dailyReminderTime = null,Object? dailyGoalMinutes = null,Object? displayName = null,Object? studentStatus = null,Object? hasCompletedOnboarding = null,Object? autoBackupEnabled = null,Object? lastTopicId = freezed,Object? lastActivityName = freezed,Object? lastDurationSeconds = freezed,Object? pomodoroMode = null,Object? pomodoroWorkMinutes = null,Object? pomodoroBreakMinutes = null,Object? pomodoroLongBreakMinutes = null,}) {
  return _then(_SettingsState(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as ThemeMode,dailyRemindersEnabled: null == dailyRemindersEnabled ? _self.dailyRemindersEnabled : dailyRemindersEnabled // ignore: cast_nullable_to_non_nullable
as bool,dailyReminderTime: null == dailyReminderTime ? _self.dailyReminderTime : dailyReminderTime // ignore: cast_nullable_to_non_nullable
as String,dailyGoalMinutes: null == dailyGoalMinutes ? _self.dailyGoalMinutes : dailyGoalMinutes // ignore: cast_nullable_to_non_nullable
as int,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,studentStatus: null == studentStatus ? _self.studentStatus : studentStatus // ignore: cast_nullable_to_non_nullable
as String,hasCompletedOnboarding: null == hasCompletedOnboarding ? _self.hasCompletedOnboarding : hasCompletedOnboarding // ignore: cast_nullable_to_non_nullable
as bool,autoBackupEnabled: null == autoBackupEnabled ? _self.autoBackupEnabled : autoBackupEnabled // ignore: cast_nullable_to_non_nullable
as bool,lastTopicId: freezed == lastTopicId ? _self.lastTopicId : lastTopicId // ignore: cast_nullable_to_non_nullable
as String?,lastActivityName: freezed == lastActivityName ? _self.lastActivityName : lastActivityName // ignore: cast_nullable_to_non_nullable
as String?,lastDurationSeconds: freezed == lastDurationSeconds ? _self.lastDurationSeconds : lastDurationSeconds // ignore: cast_nullable_to_non_nullable
as int?,pomodoroMode: null == pomodoroMode ? _self.pomodoroMode : pomodoroMode // ignore: cast_nullable_to_non_nullable
as bool,pomodoroWorkMinutes: null == pomodoroWorkMinutes ? _self.pomodoroWorkMinutes : pomodoroWorkMinutes // ignore: cast_nullable_to_non_nullable
as int,pomodoroBreakMinutes: null == pomodoroBreakMinutes ? _self.pomodoroBreakMinutes : pomodoroBreakMinutes // ignore: cast_nullable_to_non_nullable
as int,pomodoroLongBreakMinutes: null == pomodoroLongBreakMinutes ? _self.pomodoroLongBreakMinutes : pomodoroLongBreakMinutes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
