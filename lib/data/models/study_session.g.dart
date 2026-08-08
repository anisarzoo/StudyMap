// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'study_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StudySession _$StudySessionFromJson(Map<String, dynamic> json) =>
    _StudySession(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String,
      sectionId: json['sectionId'] as String,
      topicId: json['topicId'] as String,
      activityType: $enumDecode(
        _$StudyActivityTypeEnumMap,
        json['activityType'],
      ),
      status: $enumDecode(_$StudySessionStatusEnumMap, json['status']),
      startedAt: DateTime.parse(json['startedAt'] as String),
      pausedAt: json['pausedAt'] == null
          ? null
          : DateTime.parse(json['pausedAt'] as String),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
      totalPausedDurationSeconds: (json['totalPausedDurationSeconds'] as num)
          .toInt(),
      targetDurationSeconds: (json['targetDurationSeconds'] as num?)?.toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$StudySessionToJson(_StudySession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subjectId': instance.subjectId,
      'sectionId': instance.sectionId,
      'topicId': instance.topicId,
      'activityType': _$StudyActivityTypeEnumMap[instance.activityType]!,
      'status': _$StudySessionStatusEnumMap[instance.status]!,
      'startedAt': instance.startedAt.toIso8601String(),
      'pausedAt': instance.pausedAt?.toIso8601String(),
      'endedAt': instance.endedAt?.toIso8601String(),
      'totalPausedDurationSeconds': instance.totalPausedDurationSeconds,
      'targetDurationSeconds': instance.targetDurationSeconds,
      'createdAt': instance.createdAt.toIso8601String(),
    };

const _$StudyActivityTypeEnumMap = {
  StudyActivityType.reading: 'reading',
  StudyActivityType.writing: 'writing',
  StudyActivityType.problemSolving: 'problemSolving',
  StudyActivityType.flashcards: 'flashcards',
  StudyActivityType.revision: 'revision',
  StudyActivityType.other: 'other',
};

const _$StudySessionStatusEnumMap = {
  StudySessionStatus.active: 'active',
  StudySessionStatus.paused: 'paused',
  StudySessionStatus.completed: 'completed',
  StudySessionStatus.cancelled: 'cancelled',
};
