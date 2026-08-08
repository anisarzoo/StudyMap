// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_schedule.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ReviewSchedule _$ReviewScheduleFromJson(Map<String, dynamic> json) =>
    _ReviewSchedule(
      id: json['id'] as String,
      topicId: json['topicId'] as String,
      anchorDate: DateTime.parse(json['anchorDate'] as String),
      currentStage: $enumDecode(_$ReviewStageEnumMap, json['currentStage']),
      nextReviewDate: DateTime.parse(json['nextReviewDate'] as String),
      completedStages:
          (json['completedStages'] as List<dynamic>?)
              ?.map((e) => $enumDecode(_$ReviewStageEnumMap, e))
              .toList() ??
          const [],
      status:
          $enumDecodeNullable(_$ReviewStatusEnumMap, json['status']) ??
          ReviewStatus.scheduled,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$ReviewScheduleToJson(_ReviewSchedule instance) =>
    <String, dynamic>{
      'id': instance.id,
      'topicId': instance.topicId,
      'anchorDate': instance.anchorDate.toIso8601String(),
      'currentStage': _$ReviewStageEnumMap[instance.currentStage]!,
      'nextReviewDate': instance.nextReviewDate.toIso8601String(),
      'completedStages': instance.completedStages
          .map((e) => _$ReviewStageEnumMap[e]!)
          .toList(),
      'status': _$ReviewStatusEnumMap[instance.status]!,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$ReviewStageEnumMap = {
  ReviewStage.oneDay: 'oneDay',
  ReviewStage.threeDays: 'threeDays',
  ReviewStage.sevenDays: 'sevenDays',
  ReviewStage.thirtyDays: 'thirtyDays',
  ReviewStage.sixtyDays: 'sixtyDays',
  ReviewStage.ninetyDays: 'ninetyDays',
};

const _$ReviewStatusEnumMap = {
  ReviewStatus.scheduled: 'scheduled',
  ReviewStatus.due: 'due',
  ReviewStatus.completed: 'completed',
  ReviewStatus.paused: 'paused',
  ReviewStatus.archived: 'archived',
};
