// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'study_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StudySession {

 String get id; String get subjectId; String get sectionId; String get topicId; StudyActivityType get activityType; StudySessionStatus get status; DateTime get startedAt; DateTime? get pausedAt; DateTime? get endedAt; int get totalPausedDurationSeconds; int? get targetDurationSeconds; DateTime get createdAt;
/// Create a copy of StudySession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StudySessionCopyWith<StudySession> get copyWith => _$StudySessionCopyWithImpl<StudySession>(this as StudySession, _$identity);

  /// Serializes this StudySession to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StudySession&&(identical(other.id, id) || other.id == id)&&(identical(other.subjectId, subjectId) || other.subjectId == subjectId)&&(identical(other.sectionId, sectionId) || other.sectionId == sectionId)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.activityType, activityType) || other.activityType == activityType)&&(identical(other.status, status) || other.status == status)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.pausedAt, pausedAt) || other.pausedAt == pausedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.totalPausedDurationSeconds, totalPausedDurationSeconds) || other.totalPausedDurationSeconds == totalPausedDurationSeconds)&&(identical(other.targetDurationSeconds, targetDurationSeconds) || other.targetDurationSeconds == targetDurationSeconds)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,subjectId,sectionId,topicId,activityType,status,startedAt,pausedAt,endedAt,totalPausedDurationSeconds,targetDurationSeconds,createdAt);

@override
String toString() {
  return 'StudySession(id: $id, subjectId: $subjectId, sectionId: $sectionId, topicId: $topicId, activityType: $activityType, status: $status, startedAt: $startedAt, pausedAt: $pausedAt, endedAt: $endedAt, totalPausedDurationSeconds: $totalPausedDurationSeconds, targetDurationSeconds: $targetDurationSeconds, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $StudySessionCopyWith<$Res>  {
  factory $StudySessionCopyWith(StudySession value, $Res Function(StudySession) _then) = _$StudySessionCopyWithImpl;
@useResult
$Res call({
 String id, String subjectId, String sectionId, String topicId, StudyActivityType activityType, StudySessionStatus status, DateTime startedAt, DateTime? pausedAt, DateTime? endedAt, int totalPausedDurationSeconds, int? targetDurationSeconds, DateTime createdAt
});




}
/// @nodoc
class _$StudySessionCopyWithImpl<$Res>
    implements $StudySessionCopyWith<$Res> {
  _$StudySessionCopyWithImpl(this._self, this._then);

  final StudySession _self;
  final $Res Function(StudySession) _then;

/// Create a copy of StudySession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? subjectId = null,Object? sectionId = null,Object? topicId = null,Object? activityType = null,Object? status = null,Object? startedAt = null,Object? pausedAt = freezed,Object? endedAt = freezed,Object? totalPausedDurationSeconds = null,Object? targetDurationSeconds = freezed,Object? createdAt = null,}) {
  return _then(StudySession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subjectId: null == subjectId ? _self.subjectId : subjectId // ignore: cast_nullable_to_non_nullable
as String,sectionId: null == sectionId ? _self.sectionId : sectionId // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,activityType: null == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as StudyActivityType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as StudySessionStatus,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,pausedAt: freezed == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,totalPausedDurationSeconds: null == totalPausedDurationSeconds ? _self.totalPausedDurationSeconds : totalPausedDurationSeconds // ignore: cast_nullable_to_non_nullable
as int,targetDurationSeconds: freezed == targetDurationSeconds ? _self.targetDurationSeconds : targetDurationSeconds // ignore: cast_nullable_to_non_nullable
as int?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [StudySession].
extension StudySessionPatterns on StudySession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StudySession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StudySession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StudySession value)  $default,){
final _that = this;
switch (_that) {
case _StudySession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StudySession value)?  $default,){
final _that = this;
switch (_that) {
case _StudySession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String subjectId,  String sectionId,  String topicId,  StudyActivityType activityType,  StudySessionStatus status,  DateTime startedAt,  DateTime? pausedAt,  DateTime? endedAt,  int totalPausedDurationSeconds,  int? targetDurationSeconds,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StudySession() when $default != null:
return $default(_that.id,_that.subjectId,_that.sectionId,_that.topicId,_that.activityType,_that.status,_that.startedAt,_that.pausedAt,_that.endedAt,_that.totalPausedDurationSeconds,_that.targetDurationSeconds,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String subjectId,  String sectionId,  String topicId,  StudyActivityType activityType,  StudySessionStatus status,  DateTime startedAt,  DateTime? pausedAt,  DateTime? endedAt,  int totalPausedDurationSeconds,  int? targetDurationSeconds,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _StudySession():
return $default(_that.id,_that.subjectId,_that.sectionId,_that.topicId,_that.activityType,_that.status,_that.startedAt,_that.pausedAt,_that.endedAt,_that.totalPausedDurationSeconds,_that.targetDurationSeconds,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String subjectId,  String sectionId,  String topicId,  StudyActivityType activityType,  StudySessionStatus status,  DateTime startedAt,  DateTime? pausedAt,  DateTime? endedAt,  int totalPausedDurationSeconds,  int? targetDurationSeconds,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _StudySession() when $default != null:
return $default(_that.id,_that.subjectId,_that.sectionId,_that.topicId,_that.activityType,_that.status,_that.startedAt,_that.pausedAt,_that.endedAt,_that.totalPausedDurationSeconds,_that.targetDurationSeconds,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StudySession implements StudySession {
  const _StudySession({required this.id, required this.subjectId, required this.sectionId, required this.topicId, required this.activityType, required this.status, required this.startedAt, this.pausedAt, this.endedAt, required this.totalPausedDurationSeconds, this.targetDurationSeconds, required this.createdAt});
  factory _StudySession.fromJson(Map<String, dynamic> json) => _$StudySessionFromJson(json);

@override final  String id;
@override final  String subjectId;
@override final  String sectionId;
@override final  String topicId;
@override final  StudyActivityType activityType;
@override final  StudySessionStatus status;
@override final  DateTime startedAt;
@override final  DateTime? pausedAt;
@override final  DateTime? endedAt;
@override final  int totalPausedDurationSeconds;
@override final  int? targetDurationSeconds;
@override final  DateTime createdAt;

/// Create a copy of StudySession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StudySessionCopyWith<_StudySession> get copyWith => __$StudySessionCopyWithImpl<_StudySession>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StudySessionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StudySession&&(identical(other.id, id) || other.id == id)&&(identical(other.subjectId, subjectId) || other.subjectId == subjectId)&&(identical(other.sectionId, sectionId) || other.sectionId == sectionId)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.activityType, activityType) || other.activityType == activityType)&&(identical(other.status, status) || other.status == status)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.pausedAt, pausedAt) || other.pausedAt == pausedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.totalPausedDurationSeconds, totalPausedDurationSeconds) || other.totalPausedDurationSeconds == totalPausedDurationSeconds)&&(identical(other.targetDurationSeconds, targetDurationSeconds) || other.targetDurationSeconds == targetDurationSeconds)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,subjectId,sectionId,topicId,activityType,status,startedAt,pausedAt,endedAt,totalPausedDurationSeconds,targetDurationSeconds,createdAt);

@override
String toString() {
  return 'StudySession(id: $id, subjectId: $subjectId, sectionId: $sectionId, topicId: $topicId, activityType: $activityType, status: $status, startedAt: $startedAt, pausedAt: $pausedAt, endedAt: $endedAt, totalPausedDurationSeconds: $totalPausedDurationSeconds, targetDurationSeconds: $targetDurationSeconds, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$StudySessionCopyWith<$Res> implements $StudySessionCopyWith<$Res> {
  factory _$StudySessionCopyWith(_StudySession value, $Res Function(_StudySession) _then) = __$StudySessionCopyWithImpl;
@override @useResult
$Res call({
 String id, String subjectId, String sectionId, String topicId, StudyActivityType activityType, StudySessionStatus status, DateTime startedAt, DateTime? pausedAt, DateTime? endedAt, int totalPausedDurationSeconds, int? targetDurationSeconds, DateTime createdAt
});




}
/// @nodoc
class __$StudySessionCopyWithImpl<$Res>
    implements _$StudySessionCopyWith<$Res> {
  __$StudySessionCopyWithImpl(this._self, this._then);

  final _StudySession _self;
  final $Res Function(_StudySession) _then;

/// Create a copy of StudySession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? subjectId = null,Object? sectionId = null,Object? topicId = null,Object? activityType = null,Object? status = null,Object? startedAt = null,Object? pausedAt = freezed,Object? endedAt = freezed,Object? totalPausedDurationSeconds = null,Object? targetDurationSeconds = freezed,Object? createdAt = null,}) {
  return _then(_StudySession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subjectId: null == subjectId ? _self.subjectId : subjectId // ignore: cast_nullable_to_non_nullable
as String,sectionId: null == sectionId ? _self.sectionId : sectionId // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,activityType: null == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as StudyActivityType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as StudySessionStatus,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,pausedAt: freezed == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,totalPausedDurationSeconds: null == totalPausedDurationSeconds ? _self.totalPausedDurationSeconds : totalPausedDurationSeconds // ignore: cast_nullable_to_non_nullable
as int,targetDurationSeconds: freezed == targetDurationSeconds ? _self.targetDurationSeconds : targetDurationSeconds // ignore: cast_nullable_to_non_nullable
as int?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
