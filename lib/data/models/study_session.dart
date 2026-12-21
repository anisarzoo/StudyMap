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

  factory StudySession.fromJson(Map<String, dynamic> json) =>
      _$StudySessionFromJson(json);
}

extension StudySessionX on StudySession {
  /// Elapsed active study duration in seconds, excluding paused time.
  int effectiveDurationSeconds({DateTime? asOf}) {
    final end = endedAt ?? asOf ?? DateTime.now();
    var paused = totalPausedDurationSeconds;
    if (status == StudySessionStatus.paused && pausedAt != null) {
      final pauseEnd = endedAt ?? asOf ?? DateTime.now();
      final ongoingPause = pauseEnd.difference(pausedAt!).inSeconds;
      if (ongoingPause > 0) {
        paused += ongoingPause;
      }
    }
    final raw = end.difference(startedAt).inSeconds - paused;
    return raw > 0 ? raw : 0;
  }

  /// Active study duration in whole minutes (floored), excluding paused time.
  int get effectiveDurationMinutes => effectiveDurationSeconds() ~/ 60;
}
