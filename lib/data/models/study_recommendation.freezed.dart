// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'study_recommendation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StudyRecommendation {

 String get topicId; String get activityName; String get reason;
/// Create a copy of StudyRecommendation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StudyRecommendationCopyWith<StudyRecommendation> get copyWith => _$StudyRecommendationCopyWithImpl<StudyRecommendation>(this as StudyRecommendation, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StudyRecommendation&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.activityName, activityName) || other.activityName == activityName)&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode => Object.hash(runtimeType,topicId,activityName,reason);

@override
String toString() {
  return 'StudyRecommendation(topicId: $topicId, activityName: $activityName, reason: $reason)';
}


}

/// @nodoc
abstract mixin class $StudyRecommendationCopyWith<$Res>  {
  factory $StudyRecommendationCopyWith(StudyRecommendation value, $Res Function(StudyRecommendation) _then) = _$StudyRecommendationCopyWithImpl;
@useResult
$Res call({
 String topicId, String activityName, String reason
});




}
/// @nodoc
class _$StudyRecommendationCopyWithImpl<$Res>
    implements $StudyRecommendationCopyWith<$Res> {
  _$StudyRecommendationCopyWithImpl(this._self, this._then);

  final StudyRecommendation _self;
  final $Res Function(StudyRecommendation) _then;

/// Create a copy of StudyRecommendation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? topicId = null,Object? activityName = null,Object? reason = null,}) {
  return _then(StudyRecommendation(
topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,activityName: null == activityName ? _self.activityName : activityName // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StudyRecommendation].
extension StudyRecommendationPatterns on StudyRecommendation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StudyRecommendation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StudyRecommendation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StudyRecommendation value)  $default,){
final _that = this;
switch (_that) {
case _StudyRecommendation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StudyRecommendation value)?  $default,){
final _that = this;
switch (_that) {
case _StudyRecommendation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String topicId,  String activityName,  String reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StudyRecommendation() when $default != null:
return $default(_that.topicId,_that.activityName,_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String topicId,  String activityName,  String reason)  $default,) {final _that = this;
switch (_that) {
case _StudyRecommendation():
return $default(_that.topicId,_that.activityName,_that.reason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String topicId,  String activityName,  String reason)?  $default,) {final _that = this;
switch (_that) {
case _StudyRecommendation() when $default != null:
return $default(_that.topicId,_that.activityName,_that.reason);case _:
  return null;

}
}

}

/// @nodoc


class _StudyRecommendation implements StudyRecommendation {
  const _StudyRecommendation({required this.topicId, required this.activityName, required this.reason});
  

@override final  String topicId;
@override final  String activityName;
@override final  String reason;

/// Create a copy of StudyRecommendation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StudyRecommendationCopyWith<_StudyRecommendation> get copyWith => __$StudyRecommendationCopyWithImpl<_StudyRecommendation>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StudyRecommendation&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.activityName, activityName) || other.activityName == activityName)&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode => Object.hash(runtimeType,topicId,activityName,reason);

@override
String toString() {
  return 'StudyRecommendation(topicId: $topicId, activityName: $activityName, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$StudyRecommendationCopyWith<$Res> implements $StudyRecommendationCopyWith<$Res> {
  factory _$StudyRecommendationCopyWith(_StudyRecommendation value, $Res Function(_StudyRecommendation) _then) = __$StudyRecommendationCopyWithImpl;
@override @useResult
$Res call({
 String topicId, String activityName, String reason
});




}
/// @nodoc
class __$StudyRecommendationCopyWithImpl<$Res>
    implements _$StudyRecommendationCopyWith<$Res> {
  __$StudyRecommendationCopyWithImpl(this._self, this._then);

  final _StudyRecommendation _self;
  final $Res Function(_StudyRecommendation) _then;

/// Create a copy of StudyRecommendation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? topicId = null,Object? activityName = null,Object? reason = null,}) {
  return _then(_StudyRecommendation(
topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,activityName: null == activityName ? _self.activityName : activityName // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
