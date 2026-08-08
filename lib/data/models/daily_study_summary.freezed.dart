// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'daily_study_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DailyStudySummary {

 String get id; DateTime get date; int get totalStudySeconds; int get sessionsCompleted; int get topicsStudied; int get reviewsCompleted; int get flashcardsReviewed;
/// Create a copy of DailyStudySummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DailyStudySummaryCopyWith<DailyStudySummary> get copyWith => _$DailyStudySummaryCopyWithImpl<DailyStudySummary>(this as DailyStudySummary, _$identity);

  /// Serializes this DailyStudySummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DailyStudySummary&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.totalStudySeconds, totalStudySeconds) || other.totalStudySeconds == totalStudySeconds)&&(identical(other.sessionsCompleted, sessionsCompleted) || other.sessionsCompleted == sessionsCompleted)&&(identical(other.topicsStudied, topicsStudied) || other.topicsStudied == topicsStudied)&&(identical(other.reviewsCompleted, reviewsCompleted) || other.reviewsCompleted == reviewsCompleted)&&(identical(other.flashcardsReviewed, flashcardsReviewed) || other.flashcardsReviewed == flashcardsReviewed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,date,totalStudySeconds,sessionsCompleted,topicsStudied,reviewsCompleted,flashcardsReviewed);

@override
String toString() {
  return 'DailyStudySummary(id: $id, date: $date, totalStudySeconds: $totalStudySeconds, sessionsCompleted: $sessionsCompleted, topicsStudied: $topicsStudied, reviewsCompleted: $reviewsCompleted, flashcardsReviewed: $flashcardsReviewed)';
}


}

/// @nodoc
abstract mixin class $DailyStudySummaryCopyWith<$Res>  {
  factory $DailyStudySummaryCopyWith(DailyStudySummary value, $Res Function(DailyStudySummary) _then) = _$DailyStudySummaryCopyWithImpl;
@useResult
$Res call({
 String id, DateTime date, int totalStudySeconds, int sessionsCompleted, int topicsStudied, int reviewsCompleted, int flashcardsReviewed
});




}
/// @nodoc
class _$DailyStudySummaryCopyWithImpl<$Res>
    implements $DailyStudySummaryCopyWith<$Res> {
  _$DailyStudySummaryCopyWithImpl(this._self, this._then);

  final DailyStudySummary _self;
  final $Res Function(DailyStudySummary) _then;

/// Create a copy of DailyStudySummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? date = null,Object? totalStudySeconds = null,Object? sessionsCompleted = null,Object? topicsStudied = null,Object? reviewsCompleted = null,Object? flashcardsReviewed = null,}) {
  return _then(DailyStudySummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,totalStudySeconds: null == totalStudySeconds ? _self.totalStudySeconds : totalStudySeconds // ignore: cast_nullable_to_non_nullable
as int,sessionsCompleted: null == sessionsCompleted ? _self.sessionsCompleted : sessionsCompleted // ignore: cast_nullable_to_non_nullable
as int,topicsStudied: null == topicsStudied ? _self.topicsStudied : topicsStudied // ignore: cast_nullable_to_non_nullable
as int,reviewsCompleted: null == reviewsCompleted ? _self.reviewsCompleted : reviewsCompleted // ignore: cast_nullable_to_non_nullable
as int,flashcardsReviewed: null == flashcardsReviewed ? _self.flashcardsReviewed : flashcardsReviewed // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DailyStudySummary].
extension DailyStudySummaryPatterns on DailyStudySummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DailyStudySummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DailyStudySummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DailyStudySummary value)  $default,){
final _that = this;
switch (_that) {
case _DailyStudySummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DailyStudySummary value)?  $default,){
final _that = this;
switch (_that) {
case _DailyStudySummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime date,  int totalStudySeconds,  int sessionsCompleted,  int topicsStudied,  int reviewsCompleted,  int flashcardsReviewed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DailyStudySummary() when $default != null:
return $default(_that.id,_that.date,_that.totalStudySeconds,_that.sessionsCompleted,_that.topicsStudied,_that.reviewsCompleted,_that.flashcardsReviewed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime date,  int totalStudySeconds,  int sessionsCompleted,  int topicsStudied,  int reviewsCompleted,  int flashcardsReviewed)  $default,) {final _that = this;
switch (_that) {
case _DailyStudySummary():
return $default(_that.id,_that.date,_that.totalStudySeconds,_that.sessionsCompleted,_that.topicsStudied,_that.reviewsCompleted,_that.flashcardsReviewed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime date,  int totalStudySeconds,  int sessionsCompleted,  int topicsStudied,  int reviewsCompleted,  int flashcardsReviewed)?  $default,) {final _that = this;
switch (_that) {
case _DailyStudySummary() when $default != null:
return $default(_that.id,_that.date,_that.totalStudySeconds,_that.sessionsCompleted,_that.topicsStudied,_that.reviewsCompleted,_that.flashcardsReviewed);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DailyStudySummary implements DailyStudySummary {
  const _DailyStudySummary({required this.id, required this.date, this.totalStudySeconds = 0, this.sessionsCompleted = 0, this.topicsStudied = 0, this.reviewsCompleted = 0, this.flashcardsReviewed = 0});
  factory _DailyStudySummary.fromJson(Map<String, dynamic> json) => _$DailyStudySummaryFromJson(json);

@override final  String id;
@override final  DateTime date;
@override@JsonKey() final  int totalStudySeconds;
@override@JsonKey() final  int sessionsCompleted;
@override@JsonKey() final  int topicsStudied;
@override@JsonKey() final  int reviewsCompleted;
@override@JsonKey() final  int flashcardsReviewed;

/// Create a copy of DailyStudySummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DailyStudySummaryCopyWith<_DailyStudySummary> get copyWith => __$DailyStudySummaryCopyWithImpl<_DailyStudySummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DailyStudySummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DailyStudySummary&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.totalStudySeconds, totalStudySeconds) || other.totalStudySeconds == totalStudySeconds)&&(identical(other.sessionsCompleted, sessionsCompleted) || other.sessionsCompleted == sessionsCompleted)&&(identical(other.topicsStudied, topicsStudied) || other.topicsStudied == topicsStudied)&&(identical(other.reviewsCompleted, reviewsCompleted) || other.reviewsCompleted == reviewsCompleted)&&(identical(other.flashcardsReviewed, flashcardsReviewed) || other.flashcardsReviewed == flashcardsReviewed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,date,totalStudySeconds,sessionsCompleted,topicsStudied,reviewsCompleted,flashcardsReviewed);

@override
String toString() {
  return 'DailyStudySummary(id: $id, date: $date, totalStudySeconds: $totalStudySeconds, sessionsCompleted: $sessionsCompleted, topicsStudied: $topicsStudied, reviewsCompleted: $reviewsCompleted, flashcardsReviewed: $flashcardsReviewed)';
}


}

/// @nodoc
abstract mixin class _$DailyStudySummaryCopyWith<$Res> implements $DailyStudySummaryCopyWith<$Res> {
  factory _$DailyStudySummaryCopyWith(_DailyStudySummary value, $Res Function(_DailyStudySummary) _then) = __$DailyStudySummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime date, int totalStudySeconds, int sessionsCompleted, int topicsStudied, int reviewsCompleted, int flashcardsReviewed
});




}
/// @nodoc
class __$DailyStudySummaryCopyWithImpl<$Res>
    implements _$DailyStudySummaryCopyWith<$Res> {
  __$DailyStudySummaryCopyWithImpl(this._self, this._then);

  final _DailyStudySummary _self;
  final $Res Function(_DailyStudySummary) _then;

/// Create a copy of DailyStudySummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? date = null,Object? totalStudySeconds = null,Object? sessionsCompleted = null,Object? topicsStudied = null,Object? reviewsCompleted = null,Object? flashcardsReviewed = null,}) {
  return _then(_DailyStudySummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,totalStudySeconds: null == totalStudySeconds ? _self.totalStudySeconds : totalStudySeconds // ignore: cast_nullable_to_non_nullable
as int,sessionsCompleted: null == sessionsCompleted ? _self.sessionsCompleted : sessionsCompleted // ignore: cast_nullable_to_non_nullable
as int,topicsStudied: null == topicsStudied ? _self.topicsStudied : topicsStudied // ignore: cast_nullable_to_non_nullable
as int,reviewsCompleted: null == reviewsCompleted ? _self.reviewsCompleted : reviewsCompleted // ignore: cast_nullable_to_non_nullable
as int,flashcardsReviewed: null == flashcardsReviewed ? _self.flashcardsReviewed : flashcardsReviewed // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
