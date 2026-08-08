// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'review_attempt.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ReviewAttempt {

 String get id; String get reviewScheduleId; String get topicId; ReviewStage get stage; DateTime get completedAt; int get durationSeconds;
/// Create a copy of ReviewAttempt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReviewAttemptCopyWith<ReviewAttempt> get copyWith => _$ReviewAttemptCopyWithImpl<ReviewAttempt>(this as ReviewAttempt, _$identity);

  /// Serializes this ReviewAttempt to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReviewAttempt&&(identical(other.id, id) || other.id == id)&&(identical(other.reviewScheduleId, reviewScheduleId) || other.reviewScheduleId == reviewScheduleId)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.stage, stage) || other.stage == stage)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.durationSeconds, durationSeconds) || other.durationSeconds == durationSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,reviewScheduleId,topicId,stage,completedAt,durationSeconds);

@override
String toString() {
  return 'ReviewAttempt(id: $id, reviewScheduleId: $reviewScheduleId, topicId: $topicId, stage: $stage, completedAt: $completedAt, durationSeconds: $durationSeconds)';
}


}

/// @nodoc
abstract mixin class $ReviewAttemptCopyWith<$Res>  {
  factory $ReviewAttemptCopyWith(ReviewAttempt value, $Res Function(ReviewAttempt) _then) = _$ReviewAttemptCopyWithImpl;
@useResult
$Res call({
 String id, String reviewScheduleId, String topicId, ReviewStage stage, DateTime completedAt, int durationSeconds
});




}
/// @nodoc
class _$ReviewAttemptCopyWithImpl<$Res>
    implements $ReviewAttemptCopyWith<$Res> {
  _$ReviewAttemptCopyWithImpl(this._self, this._then);

  final ReviewAttempt _self;
  final $Res Function(ReviewAttempt) _then;

/// Create a copy of ReviewAttempt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? reviewScheduleId = null,Object? topicId = null,Object? stage = null,Object? completedAt = null,Object? durationSeconds = null,}) {
  return _then(ReviewAttempt(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,reviewScheduleId: null == reviewScheduleId ? _self.reviewScheduleId : reviewScheduleId // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,stage: null == stage ? _self.stage : stage // ignore: cast_nullable_to_non_nullable
as ReviewStage,completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime,durationSeconds: null == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ReviewAttempt].
extension ReviewAttemptPatterns on ReviewAttempt {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReviewAttempt value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReviewAttempt() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReviewAttempt value)  $default,){
final _that = this;
switch (_that) {
case _ReviewAttempt():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReviewAttempt value)?  $default,){
final _that = this;
switch (_that) {
case _ReviewAttempt() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String reviewScheduleId,  String topicId,  ReviewStage stage,  DateTime completedAt,  int durationSeconds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReviewAttempt() when $default != null:
return $default(_that.id,_that.reviewScheduleId,_that.topicId,_that.stage,_that.completedAt,_that.durationSeconds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String reviewScheduleId,  String topicId,  ReviewStage stage,  DateTime completedAt,  int durationSeconds)  $default,) {final _that = this;
switch (_that) {
case _ReviewAttempt():
return $default(_that.id,_that.reviewScheduleId,_that.topicId,_that.stage,_that.completedAt,_that.durationSeconds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String reviewScheduleId,  String topicId,  ReviewStage stage,  DateTime completedAt,  int durationSeconds)?  $default,) {final _that = this;
switch (_that) {
case _ReviewAttempt() when $default != null:
return $default(_that.id,_that.reviewScheduleId,_that.topicId,_that.stage,_that.completedAt,_that.durationSeconds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReviewAttempt implements ReviewAttempt {
  const _ReviewAttempt({required this.id, required this.reviewScheduleId, required this.topicId, required this.stage, required this.completedAt, required this.durationSeconds});
  factory _ReviewAttempt.fromJson(Map<String, dynamic> json) => _$ReviewAttemptFromJson(json);

@override final  String id;
@override final  String reviewScheduleId;
@override final  String topicId;
@override final  ReviewStage stage;
@override final  DateTime completedAt;
@override final  int durationSeconds;

/// Create a copy of ReviewAttempt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReviewAttemptCopyWith<_ReviewAttempt> get copyWith => __$ReviewAttemptCopyWithImpl<_ReviewAttempt>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReviewAttemptToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReviewAttempt&&(identical(other.id, id) || other.id == id)&&(identical(other.reviewScheduleId, reviewScheduleId) || other.reviewScheduleId == reviewScheduleId)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.stage, stage) || other.stage == stage)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.durationSeconds, durationSeconds) || other.durationSeconds == durationSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,reviewScheduleId,topicId,stage,completedAt,durationSeconds);

@override
String toString() {
  return 'ReviewAttempt(id: $id, reviewScheduleId: $reviewScheduleId, topicId: $topicId, stage: $stage, completedAt: $completedAt, durationSeconds: $durationSeconds)';
}


}

/// @nodoc
abstract mixin class _$ReviewAttemptCopyWith<$Res> implements $ReviewAttemptCopyWith<$Res> {
  factory _$ReviewAttemptCopyWith(_ReviewAttempt value, $Res Function(_ReviewAttempt) _then) = __$ReviewAttemptCopyWithImpl;
@override @useResult
$Res call({
 String id, String reviewScheduleId, String topicId, ReviewStage stage, DateTime completedAt, int durationSeconds
});




}
/// @nodoc
class __$ReviewAttemptCopyWithImpl<$Res>
    implements _$ReviewAttemptCopyWith<$Res> {
  __$ReviewAttemptCopyWithImpl(this._self, this._then);

  final _ReviewAttempt _self;
  final $Res Function(_ReviewAttempt) _then;

/// Create a copy of ReviewAttempt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? reviewScheduleId = null,Object? topicId = null,Object? stage = null,Object? completedAt = null,Object? durationSeconds = null,}) {
  return _then(_ReviewAttempt(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,reviewScheduleId: null == reviewScheduleId ? _self.reviewScheduleId : reviewScheduleId // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,stage: null == stage ? _self.stage : stage // ignore: cast_nullable_to_non_nullable
as ReviewStage,completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime,durationSeconds: null == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
