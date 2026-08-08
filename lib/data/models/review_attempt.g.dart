// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_attempt.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ReviewAttempt _$ReviewAttemptFromJson(Map<String, dynamic> json) =>
    _ReviewAttempt(
      id: json['id'] as String,
      reviewScheduleId: json['reviewScheduleId'] as String,
      topicId: json['topicId'] as String,
      stage: $enumDecode(_$ReviewStageEnumMap, json['stage']),
      completedAt: DateTime.parse(json['completedAt'] as String),
      durationSeconds: (json['durationSeconds'] as num).toInt(),
    );

Map<String, dynamic> _$ReviewAttemptToJson(_ReviewAttempt instance) =>
    <String, dynamic>{
      'id': instance.id,
      'reviewScheduleId': instance.reviewScheduleId,
      'topicId': instance.topicId,
      'stage': _$ReviewStageEnumMap[instance.stage]!,
      'completedAt': instance.completedAt.toIso8601String(),
      'durationSeconds': instance.durationSeconds,
    };

const _$ReviewStageEnumMap = {
  ReviewStage.oneDay: 'oneDay',
  ReviewStage.threeDays: 'threeDays',
  ReviewStage.sevenDays: 'sevenDays',
  ReviewStage.thirtyDays: 'thirtyDays',
  ReviewStage.sixtyDays: 'sixtyDays',
  ReviewStage.ninetyDays: 'ninetyDays',
};
