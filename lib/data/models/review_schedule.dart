import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/enums/review_stage.dart';
import '../../core/enums/review_status.dart';

part 'review_schedule.freezed.dart';
part 'review_schedule.g.dart';

@freezed
abstract class ReviewSchedule with _$ReviewSchedule {
  const factory ReviewSchedule({
    required String id,
    required String topicId,
    required DateTime anchorDate,
    required ReviewStage currentStage,
    required DateTime nextReviewDate,
    @Default([]) List<ReviewStage> completedStages,
    @Default(ReviewStatus.scheduled) ReviewStatus status,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _ReviewSchedule;

  factory ReviewSchedule.fromJson(Map<String, dynamic> json) => _$ReviewScheduleFromJson(json);
}
