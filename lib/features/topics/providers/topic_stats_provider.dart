import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../data/models/review_schedule.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/topic_repository.dart';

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

final _topicSessionsProvider =
    StreamProvider.family<List<StudySession>, String>((ref, topicId) {
  return ref
      .watch(studySessionRepositoryProvider)
      .watchCompletedSessionsForTopic(topicId);
});

final _topicFlashcardCountProvider =
    StreamProvider.family<int, String>((ref, topicId) {
  return ref
      .watch(flashcardRepositoryProvider)
      .watchFlashcardsCountForTopic(topicId);
});

final _topicReviewScheduleProvider =
    StreamProvider.family<ReviewSchedule?, String>((ref, topicId) {
  return ref
      .watch(reviewScheduleRepositoryProvider)
      .watchScheduleForTopic(topicId);
});

/// Reactive topic statistics derived from live Drift streams.
final topicStatsProvider =
    Provider.family<AsyncValue<TopicStats>, String>((ref, topicId) {
  final topicAsync = ref.watch(topicFutureProvider(topicId));
  final sessionsAsync = ref.watch(_topicSessionsProvider(topicId));
  final flashcardCountAsync = ref.watch(_topicFlashcardCountProvider(topicId));
  final scheduleAsync = ref.watch(_topicReviewScheduleProvider(topicId));

  if (topicAsync.hasError) {
    return AsyncValue.error(topicAsync.error!, topicAsync.stackTrace!);
  }
  if (sessionsAsync.hasError) {
    return AsyncValue.error(sessionsAsync.error!, sessionsAsync.stackTrace!);
  }
  if (flashcardCountAsync.hasError) {
    return AsyncValue.error(
      flashcardCountAsync.error!,
      flashcardCountAsync.stackTrace!,
    );
  }
  if (scheduleAsync.hasError) {
    return AsyncValue.error(scheduleAsync.error!, scheduleAsync.stackTrace!);
  }

  if ((topicAsync.isLoading && !topicAsync.hasValue) ||
      (sessionsAsync.isLoading && !sessionsAsync.hasValue) ||
      (flashcardCountAsync.isLoading && !flashcardCountAsync.hasValue) ||
      (scheduleAsync.isLoading && !scheduleAsync.hasValue)) {
    return const AsyncValue.loading();
  }

  final topic = topicAsync.valueOrNull;
  if (topic == null) {
    return AsyncValue.error(Exception('Topic not found'), StackTrace.current);
  }

  final sessions = sessionsAsync.valueOrNull ?? const [];
  int totalTime = 0;
  final activityDurations = <StudyActivityType, int>{
    for (final type in StudyActivityType.values) type: 0,
  };

  for (final session in sessions) {
    if (session.endedAt == null) continue;
    final duration = session.effectiveDurationSeconds();
    totalTime += duration;
    activityDurations[session.activityType] =
        (activityDurations[session.activityType] ?? 0) + duration;
  }

  return AsyncValue.data(
    TopicStats(
      totalStudyTimeSeconds: totalTime,
      activityDurations: activityDurations,
      flashcardCount: flashcardCountAsync.valueOrNull ?? 0,
      reviewSchedule: scheduleAsync.valueOrNull,
      status: topic.status,
    ),
  );
});
