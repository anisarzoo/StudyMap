import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/enums/review_stage.dart';

part 'review_attempt.freezed.dart';
part 'review_attempt.g.dart';

@freezed
abstract class ReviewAttempt with _$ReviewAttempt {
  const factory ReviewAttempt({
    required String id,
    required String reviewScheduleId,
    required String topicId,
    required ReviewStage stage,
    required DateTime completedAt,
    required int durationSeconds,
  }) = _ReviewAttempt;

  factory ReviewAttempt.fromJson(Map<String, dynamic> json) => _$ReviewAttemptFromJson(json);
}
