// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'study_material.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StudyMaterial {

 String get id; String get topicId; String get title; StudyMaterialType get type; String get uri; int? get fileSizeBytes; String? get fileExtension; int? get lastPage; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of StudyMaterial
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StudyMaterialCopyWith<StudyMaterial> get copyWith => _$StudyMaterialCopyWithImpl<StudyMaterial>(this as StudyMaterial, _$identity);

  /// Serializes this StudyMaterial to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StudyMaterial&&(identical(other.id, id) || other.id == id)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.title, title) || other.title == title)&&(identical(other.type, type) || other.type == type)&&(identical(other.uri, uri) || other.uri == uri)&&(identical(other.fileSizeBytes, fileSizeBytes) || other.fileSizeBytes == fileSizeBytes)&&(identical(other.fileExtension, fileExtension) || other.fileExtension == fileExtension)&&(identical(other.lastPage, lastPage) || other.lastPage == lastPage)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,topicId,title,type,uri,fileSizeBytes,fileExtension,lastPage,createdAt,updatedAt);

@override
String toString() {
  return 'StudyMaterial(id: $id, topicId: $topicId, title: $title, type: $type, uri: $uri, fileSizeBytes: $fileSizeBytes, fileExtension: $fileExtension, lastPage: $lastPage, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $StudyMaterialCopyWith<$Res>  {
  factory $StudyMaterialCopyWith(StudyMaterial value, $Res Function(StudyMaterial) _then) = _$StudyMaterialCopyWithImpl;
@useResult
$Res call({
 String id, String topicId, String title, StudyMaterialType type, String uri, int? fileSizeBytes, String? fileExtension, int? lastPage, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$StudyMaterialCopyWithImpl<$Res>
    implements $StudyMaterialCopyWith<$Res> {
  _$StudyMaterialCopyWithImpl(this._self, this._then);

  final StudyMaterial _self;
  final $Res Function(StudyMaterial) _then;

/// Create a copy of StudyMaterial
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? topicId = null,Object? title = null,Object? type = null,Object? uri = null,Object? fileSizeBytes = freezed,Object? fileExtension = freezed,Object? lastPage = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(StudyMaterial(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as StudyMaterialType,uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as String,fileSizeBytes: freezed == fileSizeBytes ? _self.fileSizeBytes : fileSizeBytes // ignore: cast_nullable_to_non_nullable
as int?,fileExtension: freezed == fileExtension ? _self.fileExtension : fileExtension // ignore: cast_nullable_to_non_nullable
as String?,lastPage: freezed == lastPage ? _self.lastPage : lastPage // ignore: cast_nullable_to_non_nullable
as int?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [StudyMaterial].
extension StudyMaterialPatterns on StudyMaterial {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StudyMaterial value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StudyMaterial() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StudyMaterial value)  $default,){
final _that = this;
switch (_that) {
case _StudyMaterial():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StudyMaterial value)?  $default,){
final _that = this;
switch (_that) {
case _StudyMaterial() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String topicId,  String title,  StudyMaterialType type,  String uri,  int? fileSizeBytes,  String? fileExtension,  int? lastPage,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StudyMaterial() when $default != null:
return $default(_that.id,_that.topicId,_that.title,_that.type,_that.uri,_that.fileSizeBytes,_that.fileExtension,_that.lastPage,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String topicId,  String title,  StudyMaterialType type,  String uri,  int? fileSizeBytes,  String? fileExtension,  int? lastPage,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _StudyMaterial():
return $default(_that.id,_that.topicId,_that.title,_that.type,_that.uri,_that.fileSizeBytes,_that.fileExtension,_that.lastPage,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String topicId,  String title,  StudyMaterialType type,  String uri,  int? fileSizeBytes,  String? fileExtension,  int? lastPage,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _StudyMaterial() when $default != null:
return $default(_that.id,_that.topicId,_that.title,_that.type,_that.uri,_that.fileSizeBytes,_that.fileExtension,_that.lastPage,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StudyMaterial implements StudyMaterial {
  const _StudyMaterial({required this.id, required this.topicId, required this.title, required this.type, required this.uri, this.fileSizeBytes, this.fileExtension, this.lastPage, required this.createdAt, required this.updatedAt});
  factory _StudyMaterial.fromJson(Map<String, dynamic> json) => _$StudyMaterialFromJson(json);

@override final  String id;
@override final  String topicId;
@override final  String title;
@override final  StudyMaterialType type;
@override final  String uri;
@override final  int? fileSizeBytes;
@override final  String? fileExtension;
@override final  int? lastPage;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of StudyMaterial
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StudyMaterialCopyWith<_StudyMaterial> get copyWith => __$StudyMaterialCopyWithImpl<_StudyMaterial>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StudyMaterialToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StudyMaterial&&(identical(other.id, id) || other.id == id)&&(identical(other.topicId, topicId) || other.topicId == topicId)&&(identical(other.title, title) || other.title == title)&&(identical(other.type, type) || other.type == type)&&(identical(other.uri, uri) || other.uri == uri)&&(identical(other.fileSizeBytes, fileSizeBytes) || other.fileSizeBytes == fileSizeBytes)&&(identical(other.fileExtension, fileExtension) || other.fileExtension == fileExtension)&&(identical(other.lastPage, lastPage) || other.lastPage == lastPage)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,topicId,title,type,uri,fileSizeBytes,fileExtension,lastPage,createdAt,updatedAt);

@override
String toString() {
  return 'StudyMaterial(id: $id, topicId: $topicId, title: $title, type: $type, uri: $uri, fileSizeBytes: $fileSizeBytes, fileExtension: $fileExtension, lastPage: $lastPage, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$StudyMaterialCopyWith<$Res> implements $StudyMaterialCopyWith<$Res> {
  factory _$StudyMaterialCopyWith(_StudyMaterial value, $Res Function(_StudyMaterial) _then) = __$StudyMaterialCopyWithImpl;
@override @useResult
$Res call({
 String id, String topicId, String title, StudyMaterialType type, String uri, int? fileSizeBytes, String? fileExtension, int? lastPage, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$StudyMaterialCopyWithImpl<$Res>
    implements _$StudyMaterialCopyWith<$Res> {
  __$StudyMaterialCopyWithImpl(this._self, this._then);

  final _StudyMaterial _self;
  final $Res Function(_StudyMaterial) _then;

/// Create a copy of StudyMaterial
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? topicId = null,Object? title = null,Object? type = null,Object? uri = null,Object? fileSizeBytes = freezed,Object? fileExtension = freezed,Object? lastPage = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_StudyMaterial(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,topicId: null == topicId ? _self.topicId : topicId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as StudyMaterialType,uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as String,fileSizeBytes: freezed == fileSizeBytes ? _self.fileSizeBytes : fileSizeBytes // ignore: cast_nullable_to_non_nullable
as int?,fileExtension: freezed == fileExtension ? _self.fileExtension : fileExtension // ignore: cast_nullable_to_non_nullable
as String?,lastPage: freezed == lastPage ? _self.lastPage : lastPage // ignore: cast_nullable_to_non_nullable
as int?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
