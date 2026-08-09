import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../data/models/review_schedule.dart';

class TopicStats {
  final int totalStudyTimeSeconds;
  final Map<StudyActivityType, int> activityDurations;
  final int flashcardCount;
  final ReviewSchedule? reviewSchedule;
  final TopicStatus status;

  TopicStats({
    required this.totalStudyTimeSeconds,
    required this.activityDurations,
    required this.flashcardCount,
    required this.reviewSchedule,
    required this.status,
  });
}

final topicStatsProvider = FutureProvider.family<TopicStats, String>((ref, topicId) async {
  final studyRepo = ref.read(studySessionRepositoryProvider);
  final flashcardRepo = ref.read(flashcardRepositoryProvider);
  final reviewRepo = ref.read(reviewScheduleRepositoryProvider);
  final topicRepo = ref.read(topicRepositoryProvider);

  final topic = await topicRepo.getTopic(topicId);
  if (topic == null) {
    throw Exception('Topic not found');
  }

  final sessions = await studyRepo.getCompletedSessionsForTopic(topicId);
  final flashcardCount = await flashcardRepo.getFlashcardsCountForTopic(topicId);
  final schedule = await reviewRepo.getScheduleForTopic(topicId);

  int totalTime = 0;
  final activityDurations = <StudyActivityType, int>{
    for (var type in StudyActivityType.values) type: 0,
  };

  for (final session in sessions) {
    if (session.endedAt != null) {
      final duration = session.endedAt!.difference(session.startedAt).inSeconds;
      totalTime += duration;
      activityDurations[session.activityType] = (activityDurations[session.activityType] ?? 0) + duration;
    }
  }

  return TopicStats(
    totalStudyTimeSeconds: totalTime,
    activityDurations: activityDurations,
    flashcardCount: flashcardCount,
    reviewSchedule: schedule,
    status: topic.status,
  );
});
