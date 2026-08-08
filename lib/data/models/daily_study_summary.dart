import 'package:freezed_annotation/freezed_annotation.dart';

part 'daily_study_summary.freezed.dart';
part 'daily_study_summary.g.dart';

@freezed
abstract class DailyStudySummary with _$DailyStudySummary {
  const factory DailyStudySummary({
    required String id,
    required DateTime date, // Normalized to midnight
    @Default(0) int totalStudySeconds,
    @Default(0) int sessionsCompleted,
    @Default(0) int topicsStudied,
    @Default(0) int reviewsCompleted,
    @Default(0) int flashcardsReviewed,
  }) = _DailyStudySummary;

  factory DailyStudySummary.fromJson(Map<String, dynamic> json) => _$DailyStudySummaryFromJson(json);
}
