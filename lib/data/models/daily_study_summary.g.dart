// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_study_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DailyStudySummary _$DailyStudySummaryFromJson(Map<String, dynamic> json) =>
    _DailyStudySummary(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      totalStudySeconds: (json['totalStudySeconds'] as num?)?.toInt() ?? 0,
      sessionsCompleted: (json['sessionsCompleted'] as num?)?.toInt() ?? 0,
      topicsStudied: (json['topicsStudied'] as num?)?.toInt() ?? 0,
      reviewsCompleted: (json['reviewsCompleted'] as num?)?.toInt() ?? 0,
      flashcardsReviewed: (json['flashcardsReviewed'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$DailyStudySummaryToJson(_DailyStudySummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'date': instance.date.toIso8601String(),
      'totalStudySeconds': instance.totalStudySeconds,
      'sessionsCompleted': instance.sessionsCompleted,
      'topicsStudied': instance.topicsStudied,
      'reviewsCompleted': instance.reviewsCompleted,
      'flashcardsReviewed': instance.flashcardsReviewed,
    };
