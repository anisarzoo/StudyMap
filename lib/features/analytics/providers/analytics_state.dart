import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../data/models/daily_study_summary.dart';

part 'analytics_state.freezed.dart';

@freezed
abstract class AnalyticsState with _$AnalyticsState {
  const factory AnalyticsState({
    @Default(true) bool isLoading,
    @Default([]) List<DailyStudySummary> dailySummaries,
    @Default({}) Map<String, int> timeBySubjectId,
    @Default({}) Map<String, int> timeByTopicId,
    @Default({}) Map<StudyActivityType, int> timeByActivity,
    @Default({}) Map<String, int> timeByTimeOfDay,
    @Default({}) Map<DateTime, int> heatmapCounts,
    @Default(0) int totalTimeSeconds,
    @Default(0) int previousPeriodSeconds,
    @Default(0) int longestDaySeconds,
    @Default(0) int averageDaySeconds,
    @Default(0) int totalSessions,
    @Default(0) int windowDays,
  }) = _AnalyticsState;
}
