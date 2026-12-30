// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'topic.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Topic _$TopicFromJson(Map<String, dynamic> json) => _Topic(
  id: json['id'] as String,
  sectionId: json['sectionId'] as String,
  parentTopicId: json['parentTopicId'] as String?,
  name: json['name'] as String,
  status:
      $enumDecodeNullable(_$TopicStatusEnumMap, json['status']) ??
      TopicStatus.notStarted,
  notes: json['notes'] as String?,
  sortOrder: (json['sortOrder'] as num).toInt(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$TopicToJson(_Topic instance) => <String, dynamic>{
  'id': instance.id,
  'sectionId': instance.sectionId,
  'parentTopicId': instance.parentTopicId,
  'name': instance.name,
  'status': _$TopicStatusEnumMap[instance.status]!,
  'notes': instance.notes,
  'sortOrder': instance.sortOrder,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};

const _$TopicStatusEnumMap = {
  TopicStatus.notStarted: 'notStarted',
  TopicStatus.inProgress: 'inProgress',
  TopicStatus.completed: 'completed',
};
