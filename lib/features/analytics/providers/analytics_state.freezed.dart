// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'analytics_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AnalyticsState {

 bool get isLoading; List<DailyStudySummary> get dailySummaries; Map<String, int> get timeBySubjectId; Map<String, int> get timeByTopicId; Map<StudyActivityType, int> get timeByActivity; int get totalTimeSeconds; int get longestDaySeconds; int get averageDaySeconds; int get totalSessions; int get windowDays;
/// Create a copy of AnalyticsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AnalyticsStateCopyWith<AnalyticsState> get copyWith => _$AnalyticsStateCopyWithImpl<AnalyticsState>(this as AnalyticsState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AnalyticsState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other.dailySummaries, dailySummaries)&&const DeepCollectionEquality().equals(other.timeBySubjectId, timeBySubjectId)&&const DeepCollectionEquality().equals(other.timeByTopicId, timeByTopicId)&&const DeepCollectionEquality().equals(other.timeByActivity, timeByActivity)&&(identical(other.totalTimeSeconds, totalTimeSeconds) || other.totalTimeSeconds == totalTimeSeconds)&&(identical(other.longestDaySeconds, longestDaySeconds) || other.longestDaySeconds == longestDaySeconds)&&(identical(other.averageDaySeconds, averageDaySeconds) || other.averageDaySeconds == averageDaySeconds)&&(identical(other.totalSessions, totalSessions) || other.totalSessions == totalSessions)&&(identical(other.windowDays, windowDays) || other.windowDays == windowDays));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,const DeepCollectionEquality().hash(dailySummaries),const DeepCollectionEquality().hash(timeBySubjectId),const DeepCollectionEquality().hash(timeByTopicId),const DeepCollectionEquality().hash(timeByActivity),totalTimeSeconds,longestDaySeconds,averageDaySeconds,totalSessions,windowDays);

@override
String toString() {
  return 'AnalyticsState(isLoading: $isLoading, dailySummaries: $dailySummaries, timeBySubjectId: $timeBySubjectId, timeByTopicId: $timeByTopicId, timeByActivity: $timeByActivity, totalTimeSeconds: $totalTimeSeconds, longestDaySeconds: $longestDaySeconds, averageDaySeconds: $averageDaySeconds, totalSessions: $totalSessions, windowDays: $windowDays)';
}


}

/// @nodoc
abstract mixin class $AnalyticsStateCopyWith<$Res>  {
  factory $AnalyticsStateCopyWith(AnalyticsState value, $Res Function(AnalyticsState) _then) = _$AnalyticsStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, List<DailyStudySummary> dailySummaries, Map<String, int> timeBySubjectId, Map<String, int> timeByTopicId, Map<StudyActivityType, int> timeByActivity, int totalTimeSeconds, int longestDaySeconds, int averageDaySeconds, int totalSessions, int windowDays
});




}
/// @nodoc
class _$AnalyticsStateCopyWithImpl<$Res>
    implements $AnalyticsStateCopyWith<$Res> {
  _$AnalyticsStateCopyWithImpl(this._self, this._then);

  final AnalyticsState _self;
  final $Res Function(AnalyticsState) _then;

/// Create a copy of AnalyticsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? dailySummaries = null,Object? timeBySubjectId = null,Object? timeByTopicId = null,Object? timeByActivity = null,Object? totalTimeSeconds = null,Object? longestDaySeconds = null,Object? averageDaySeconds = null,Object? totalSessions = null,Object? windowDays = null,}) {
  return _then(AnalyticsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,dailySummaries: null == dailySummaries ? _self.dailySummaries : dailySummaries // ignore: cast_nullable_to_non_nullable
as List<DailyStudySummary>,timeBySubjectId: null == timeBySubjectId ? _self.timeBySubjectId : timeBySubjectId // ignore: cast_nullable_to_non_nullable
as Map<String, int>,timeByTopicId: null == timeByTopicId ? _self.timeByTopicId : timeByTopicId // ignore: cast_nullable_to_non_nullable
as Map<String, int>,timeByActivity: null == timeByActivity ? _self.timeByActivity : timeByActivity // ignore: cast_nullable_to_non_nullable
as Map<StudyActivityType, int>,totalTimeSeconds: null == totalTimeSeconds ? _self.totalTimeSeconds : totalTimeSeconds // ignore: cast_nullable_to_non_nullable
as int,longestDaySeconds: null == longestDaySeconds ? _self.longestDaySeconds : longestDaySeconds // ignore: cast_nullable_to_non_nullable
as int,averageDaySeconds: null == averageDaySeconds ? _self.averageDaySeconds : averageDaySeconds // ignore: cast_nullable_to_non_nullable
as int,totalSessions: null == totalSessions ? _self.totalSessions : totalSessions // ignore: cast_nullable_to_non_nullable
as int,windowDays: null == windowDays ? _self.windowDays : windowDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AnalyticsState].
extension AnalyticsStatePatterns on AnalyticsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AnalyticsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AnalyticsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AnalyticsState value)  $default,){
final _that = this;
switch (_that) {
case _AnalyticsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AnalyticsState value)?  $default,){
final _that = this;
switch (_that) {
case _AnalyticsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  List<DailyStudySummary> dailySummaries,  Map<String, int> timeBySubjectId,  Map<String, int> timeByTopicId,  Map<StudyActivityType, int> timeByActivity,  int totalTimeSeconds,  int longestDaySeconds,  int averageDaySeconds,  int totalSessions,  int windowDays)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AnalyticsState() when $default != null:
return $default(_that.isLoading,_that.dailySummaries,_that.timeBySubjectId,_that.timeByTopicId,_that.timeByActivity,_that.totalTimeSeconds,_that.longestDaySeconds,_that.averageDaySeconds,_that.totalSessions,_that.windowDays);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  List<DailyStudySummary> dailySummaries,  Map<String, int> timeBySubjectId,  Map<String, int> timeByTopicId,  Map<StudyActivityType, int> timeByActivity,  int totalTimeSeconds,  int longestDaySeconds,  int averageDaySeconds,  int totalSessions,  int windowDays)  $default,) {final _that = this;
switch (_that) {
case _AnalyticsState():
return $default(_that.isLoading,_that.dailySummaries,_that.timeBySubjectId,_that.timeByTopicId,_that.timeByActivity,_that.totalTimeSeconds,_that.longestDaySeconds,_that.averageDaySeconds,_that.totalSessions,_that.windowDays);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  List<DailyStudySummary> dailySummaries,  Map<String, int> timeBySubjectId,  Map<String, int> timeByTopicId,  Map<StudyActivityType, int> timeByActivity,  int totalTimeSeconds,  int longestDaySeconds,  int averageDaySeconds,  int totalSessions,  int windowDays)?  $default,) {final _that = this;
switch (_that) {
case _AnalyticsState() when $default != null:
return $default(_that.isLoading,_that.dailySummaries,_that.timeBySubjectId,_that.timeByTopicId,_that.timeByActivity,_that.totalTimeSeconds,_that.longestDaySeconds,_that.averageDaySeconds,_that.totalSessions,_that.windowDays);case _:
  return null;

}
}

}

/// @nodoc


class _AnalyticsState implements AnalyticsState {
  const _AnalyticsState({this.isLoading = true,  List<DailyStudySummary> dailySummaries = const [],  Map<String, int> timeBySubjectId = const {},  Map<String, int> timeByTopicId = const {},  Map<StudyActivityType, int> timeByActivity = const {}, this.totalTimeSeconds = 0, this.longestDaySeconds = 0, this.averageDaySeconds = 0, this.totalSessions = 0, this.windowDays = 0}): _dailySummaries = dailySummaries,_timeBySubjectId = timeBySubjectId,_timeByTopicId = timeByTopicId,_timeByActivity = timeByActivity;
  

@override@JsonKey() final  bool isLoading;
 final  List<DailyStudySummary> _dailySummaries;
@override@JsonKey() List<DailyStudySummary> get dailySummaries {
  if (_dailySummaries is EqualUnmodifiableListView) return _dailySummaries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dailySummaries);
}

 final  Map<String, int> _timeBySubjectId;
@override@JsonKey() Map<String, int> get timeBySubjectId {
  if (_timeBySubjectId is EqualUnmodifiableMapView) return _timeBySubjectId;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_timeBySubjectId);
}

 final  Map<String, int> _timeByTopicId;
@override@JsonKey() Map<String, int> get timeByTopicId {
  if (_timeByTopicId is EqualUnmodifiableMapView) return _timeByTopicId;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_timeByTopicId);
}

 final  Map<StudyActivityType, int> _timeByActivity;
@override@JsonKey() Map<StudyActivityType, int> get timeByActivity {
  if (_timeByActivity is EqualUnmodifiableMapView) return _timeByActivity;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_timeByActivity);
}

@override@JsonKey() final  int totalTimeSeconds;
@override@JsonKey() final  int longestDaySeconds;
@override@JsonKey() final  int averageDaySeconds;
@override@JsonKey() final  int totalSessions;
@override@JsonKey() final  int windowDays;

/// Create a copy of AnalyticsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AnalyticsStateCopyWith<_AnalyticsState> get copyWith => __$AnalyticsStateCopyWithImpl<_AnalyticsState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AnalyticsState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other._dailySummaries, _dailySummaries)&&const DeepCollectionEquality().equals(other._timeBySubjectId, _timeBySubjectId)&&const DeepCollectionEquality().equals(other._timeByTopicId, _timeByTopicId)&&const DeepCollectionEquality().equals(other._timeByActivity, _timeByActivity)&&(identical(other.totalTimeSeconds, totalTimeSeconds) || other.totalTimeSeconds == totalTimeSeconds)&&(identical(other.longestDaySeconds, longestDaySeconds) || other.longestDaySeconds == longestDaySeconds)&&(identical(other.averageDaySeconds, averageDaySeconds) || other.averageDaySeconds == averageDaySeconds)&&(identical(other.totalSessions, totalSessions) || other.totalSessions == totalSessions)&&(identical(other.windowDays, windowDays) || other.windowDays == windowDays));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,const DeepCollectionEquality().hash(_dailySummaries),const DeepCollectionEquality().hash(_timeBySubjectId),const DeepCollectionEquality().hash(_timeByTopicId),const DeepCollectionEquality().hash(_timeByActivity),totalTimeSeconds,longestDaySeconds,averageDaySeconds,totalSessions,windowDays);

@override
String toString() {
  return 'AnalyticsState(isLoading: $isLoading, dailySummaries: $dailySummaries, timeBySubjectId: $timeBySubjectId, timeByTopicId: $timeByTopicId, timeByActivity: $timeByActivity, totalTimeSeconds: $totalTimeSeconds, longestDaySeconds: $longestDaySeconds, averageDaySeconds: $averageDaySeconds, totalSessions: $totalSessions, windowDays: $windowDays)';
}


}

/// @nodoc
abstract mixin class _$AnalyticsStateCopyWith<$Res> implements $AnalyticsStateCopyWith<$Res> {
  factory _$AnalyticsStateCopyWith(_AnalyticsState value, $Res Function(_AnalyticsState) _then) = __$AnalyticsStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, List<DailyStudySummary> dailySummaries, Map<String, int> timeBySubjectId, Map<String, int> timeByTopicId, Map<StudyActivityType, int> timeByActivity, int totalTimeSeconds, int longestDaySeconds, int averageDaySeconds, int totalSessions, int windowDays
});




}
/// @nodoc
class __$AnalyticsStateCopyWithImpl<$Res>
    implements _$AnalyticsStateCopyWith<$Res> {
  __$AnalyticsStateCopyWithImpl(this._self, this._then);

  final _AnalyticsState _self;
  final $Res Function(_AnalyticsState) _then;

/// Create a copy of AnalyticsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? dailySummaries = null,Object? timeBySubjectId = null,Object? timeByTopicId = null,Object? timeByActivity = null,Object? totalTimeSeconds = null,Object? longestDaySeconds = null,Object? averageDaySeconds = null,Object? totalSessions = null,Object? windowDays = null,}) {
  return _then(_AnalyticsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,dailySummaries: null == dailySummaries ? _self._dailySummaries : dailySummaries // ignore: cast_nullable_to_non_nullable
as List<DailyStudySummary>,timeBySubjectId: null == timeBySubjectId ? _self._timeBySubjectId : timeBySubjectId // ignore: cast_nullable_to_non_nullable
as Map<String, int>,timeByTopicId: null == timeByTopicId ? _self._timeByTopicId : timeByTopicId // ignore: cast_nullable_to_non_nullable
as Map<String, int>,timeByActivity: null == timeByActivity ? _self._timeByActivity : timeByActivity // ignore: cast_nullable_to_non_nullable
as Map<StudyActivityType, int>,totalTimeSeconds: null == totalTimeSeconds ? _self.totalTimeSeconds : totalTimeSeconds // ignore: cast_nullable_to_non_nullable
as int,longestDaySeconds: null == longestDaySeconds ? _self.longestDaySeconds : longestDaySeconds // ignore: cast_nullable_to_non_nullable
as int,averageDaySeconds: null == averageDaySeconds ? _self.averageDaySeconds : averageDaySeconds // ignore: cast_nullable_to_non_nullable
as int,totalSessions: null == totalSessions ? _self.totalSessions : totalSessions // ignore: cast_nullable_to_non_nullable
as int,windowDays: null == windowDays ? _self.windowDays : windowDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
