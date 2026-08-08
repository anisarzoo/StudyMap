import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/enums/study_activity_type.dart';
import '../../core/enums/study_session_status.dart';

part 'study_session.freezed.dart';
part 'study_session.g.dart';

@freezed
abstract class StudySession with _$StudySession {
  const factory StudySession({
    required String id,
    required String subjectId,
    required String sectionId,
    required String topicId,
    required StudyActivityType activityType,
    required StudySessionStatus status,
    required DateTime startedAt,
    DateTime? pausedAt,
    DateTime? endedAt,
    required int totalPausedDurationSeconds,
    int? targetDurationSeconds,
    required DateTime createdAt,
  }) = _StudySession;

  factory StudySession.fromJson(Map<String, dynamic> json) => _$StudySessionFromJson(json);
}
