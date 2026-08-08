// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'review_schedule.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ReviewSchedule {

 String get id; String get topicId; DateTime get anchorDate; ReviewStage get currentStage; DateTime get nextReviewDate; List<ReviewStage> get completedStages; ReviewStatus get status; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of ReviewSchedule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReviewScheduleCopyWith<ReviewSchedule> get copyWith => _$ReviewScheduleCopyWithImpl<ReviewSchedule>(this as ReviewSchedule, _$identity);

  /// Serializes this ReviewSchedule to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReviewSchedule&&(identical(other.id, id) || other.id == id)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.anchorDate, anchorDate) || other.anchorDate == anchorDate)&&(identical(other.currentStage, currentStage) || other.currentStage == currentStage)&&(identical(other.nextReviewDate, nextReviewDate) || other.nextReviewDate == nextReviewDate)&&const DeepCollectionEquality().equals(other.completedStages, completedStages)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,topicId,anchorDate,currentStage,nextReviewDate,const DeepCollectionEquality().hash(completedStages),status,createdAt,updatedAt);

@override
String toString() {
  return 'ReviewSchedule(id: $id, topicId: $topicId, anchorDate: $anchorDate, currentStage: $currentStage, nextReviewDate: $nextReviewDate, completedStages: $completedStages, status: $status, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $ReviewScheduleCopyWith<$Res>  {
  factory $ReviewScheduleCopyWith(ReviewSchedule value, $Res Function(ReviewSchedule) _then) = _$ReviewScheduleCopyWithImpl;
@useResult
$Res call({
 String id, String topicId, DateTime anchorDate, ReviewStage currentStage, DateTime nextReviewDate, List<ReviewStage> completedStages, ReviewStatus status, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$ReviewScheduleCopyWithImpl<$Res>
    implements $ReviewScheduleCopyWith<$Res> {
  _$ReviewScheduleCopyWithImpl(this._self, this._then);

  final ReviewSchedule _self;
  final $Res Function(ReviewSchedule) _then;

/// Create a copy of ReviewSchedule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? topicId = null,Object? anchorDate = null,Object? currentStage = null,Object? nextReviewDate = null,Object? completedStages = null,Object? status = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(ReviewSchedule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,anchorDate: null == anchorDate ? _self.anchorDate : anchorDate // ignore: cast_nullable_to_non_nullable
as DateTime,currentStage: null == currentStage ? _self.currentStage : currentStage // ignore: cast_nullable_to_non_nullable
as ReviewStage,nextReviewDate: null == nextReviewDate ? _self.nextReviewDate : nextReviewDate // ignore: cast_nullable_to_non_nullable
as DateTime,completedStages: null == completedStages ? _self.completedStages : completedStages // ignore: cast_nullable_to_non_nullable
as List<ReviewStage>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReviewStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ReviewSchedule].
extension ReviewSchedulePatterns on ReviewSchedule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReviewSchedule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReviewSchedule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReviewSchedule value)  $default,){
final _that = this;
switch (_that) {
case _ReviewSchedule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReviewSchedule value)?  $default,){
final _that = this;
switch (_that) {
case _ReviewSchedule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String topicId,  DateTime anchorDate,  ReviewStage currentStage,  DateTime nextReviewDate,  List<ReviewStage> completedStages,  ReviewStatus status,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReviewSchedule() when $default != null:
return $default(_that.id,_that.topicId,_that.anchorDate,_that.currentStage,_that.nextReviewDate,_that.completedStages,_that.status,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String topicId,  DateTime anchorDate,  ReviewStage currentStage,  DateTime nextReviewDate,  List<ReviewStage> completedStages,  ReviewStatus status,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _ReviewSchedule():
return $default(_that.id,_that.topicId,_that.anchorDate,_that.currentStage,_that.nextReviewDate,_that.completedStages,_that.status,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String topicId,  DateTime anchorDate,  ReviewStage currentStage,  DateTime nextReviewDate,  List<ReviewStage> completedStages,  ReviewStatus status,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _ReviewSchedule() when $default != null:
return $default(_that.id,_that.topicId,_that.anchorDate,_that.currentStage,_that.nextReviewDate,_that.completedStages,_that.status,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReviewSchedule implements ReviewSchedule {
  const _ReviewSchedule({required this.id, required this.topicId, required this.anchorDate, required this.currentStage, required this.nextReviewDate,  List<ReviewStage> completedStages = const [], this.status = ReviewStatus.scheduled, required this.createdAt, required this.updatedAt}): _completedStages = completedStages;
  factory _ReviewSchedule.fromJson(Map<String, dynamic> json) => _$ReviewScheduleFromJson(json);

@override final  String id;
@override final  String topicId;
@override final  DateTime anchorDate;
@override final  ReviewStage currentStage;
@override final  DateTime nextReviewDate;
 final  List<ReviewStage> _completedStages;
@override@JsonKey() List<ReviewStage> get completedStages {
  if (_completedStages is EqualUnmodifiableListView) return _completedStages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_completedStages);
}

@override@JsonKey() final  ReviewStatus status;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of ReviewSchedule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReviewScheduleCopyWith<_ReviewSchedule> get copyWith => __$ReviewScheduleCopyWithImpl<_ReviewSchedule>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReviewScheduleToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReviewSchedule&&(identical(other.id, id) || other.id == id)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.anchorDate, anchorDate) || other.anchorDate == anchorDate)&&(identical(other.currentStage, currentStage) || other.currentStage == currentStage)&&(identical(other.nextReviewDate, nextReviewDate) || other.nextReviewDate == nextReviewDate)&&const DeepCollectionEquality().equals(other._completedStages, _completedStages)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,topicId,anchorDate,currentStage,nextReviewDate,const DeepCollectionEquality().hash(_completedStages),status,createdAt,updatedAt);

@override
String toString() {
  return 'ReviewSchedule(id: $id, topicId: $topicId, anchorDate: $anchorDate, currentStage: $currentStage, nextReviewDate: $nextReviewDate, completedStages: $completedStages, status: $status, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$ReviewScheduleCopyWith<$Res> implements $ReviewScheduleCopyWith<$Res> {
  factory _$ReviewScheduleCopyWith(_ReviewSchedule value, $Res Function(_ReviewSchedule) _then) = __$ReviewScheduleCopyWithImpl;
@override @useResult
$Res call({
 String id, String topicId, DateTime anchorDate, ReviewStage currentStage, DateTime nextReviewDate, List<ReviewStage> completedStages, ReviewStatus status, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$ReviewScheduleCopyWithImpl<$Res>
    implements _$ReviewScheduleCopyWith<$Res> {
  __$ReviewScheduleCopyWithImpl(this._self, this._then);

  final _ReviewSchedule _self;
  final $Res Function(_ReviewSchedule) _then;

/// Create a copy of ReviewSchedule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? topicId = null,Object? anchorDate = null,Object? currentStage = null,Object? nextReviewDate = null,Object? completedStages = null,Object? status = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_ReviewSchedule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,anchorDate: null == anchorDate ? _self.anchorDate : anchorDate // ignore: cast_nullable_to_non_nullable
as DateTime,currentStage: null == currentStage ? _self.currentStage : currentStage // ignore: cast_nullable_to_non_nullable
as ReviewStage,nextReviewDate: null == nextReviewDate ? _self.nextReviewDate : nextReviewDate // ignore: cast_nullable_to_non_nullable
as DateTime,completedStages: null == completedStages ? _self._completedStages : completedStages // ignore: cast_nullable_to_non_nullable
as List<ReviewStage>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReviewStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
