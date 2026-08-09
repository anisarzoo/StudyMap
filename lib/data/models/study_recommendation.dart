import 'package:freezed_annotation/freezed_annotation.dart';

part 'study_recommendation.freezed.dart';

@freezed
abstract class StudyRecommendation with _$StudyRecommendation {
  const factory StudyRecommendation({
    required String topicId,
    required String activityName,
    required String reason,
  }) = _StudyRecommendation;
}
