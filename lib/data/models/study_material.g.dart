// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'study_material.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StudyMaterial _$StudyMaterialFromJson(Map<String, dynamic> json) =>
    _StudyMaterial(
      id: json['id'] as String,
      topicId: json['topicId'] as String,
      title: json['title'] as String,
      type: $enumDecode(_$StudyMaterialTypeEnumMap, json['type']),
      uri: json['uri'] as String,
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
      fileExtension: json['fileExtension'] as String?,
      lastPage: (json['lastPage'] as num?)?.toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$StudyMaterialToJson(_StudyMaterial instance) =>
    <String, dynamic>{
      'id': instance.id,
      'topicId': instance.topicId,
      'title': instance.title,
      'type': _$StudyMaterialTypeEnumMap[instance.type]!,
      'uri': instance.uri,
      'fileSizeBytes': instance.fileSizeBytes,
      'fileExtension': instance.fileExtension,
      'lastPage': instance.lastPage,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$StudyMaterialTypeEnumMap = {
  StudyMaterialType.localFile: 'localFile',
  StudyMaterialType.webLink: 'webLink',
};
