import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/review_status.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/providers/clock_provider.dart';
import '../../topics/providers/topic_stats_provider.dart';
import 'topic_provider.dart';

class SectionStats {
  final int totalStudyTimeSeconds;
  final int reviewsDue;
  final int flashcardCount;
  final int completedTopics;
  final int totalTopics;
  final double progress;

  SectionStats({
    required this.totalStudyTimeSeconds,
    required this.reviewsDue,
    required this.flashcardCount,
    required this.completedTopics,
    required this.totalTopics,
    required this.progress,
  });
}

/// Reactive section statistics aggregated from child topic streams.
final sectionStatsProvider =
    Provider.family<AsyncValue<SectionStats>, String>((ref, sectionId) {
  final topicsAsync = ref.watch(topicsProvider(sectionId));
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();

  if (topicsAsync.hasError) {
    return AsyncValue.error(topicsAsync.error!, topicsAsync.stackTrace!);
  }
  if (topicsAsync.isLoading && !topicsAsync.hasValue) {
    return const AsyncValue.loading();
  }

  final topics = topicsAsync.valueOrNull ?? const [];
  int totalTime = 0;
  int reviewsDue = 0;
  int flashcards = 0;
  int completed = 0;

  for (final topic in topics) {
    final statsAsync = ref.watch(topicStatsProvider(topic.id));
    if (statsAsync.hasError) {
      return AsyncValue.error(statsAsync.error!, statsAsync.stackTrace!);
    }
    final stats = statsAsync.valueOrNull;
    if (stats == null) {
      return const AsyncValue.loading();
    }

    totalTime += stats.totalStudyTimeSeconds;
    flashcards += stats.flashcardCount;
    final schedule = stats.reviewSchedule;
    if (schedule != null &&
        schedule.status == ReviewStatus.scheduled &&
        !schedule.nextReviewDate.isAfter(now)) {
      reviewsDue++;
    }
    if (stats.status == TopicStatus.completed) {
      completed++;
    }
  }

  return AsyncValue.data(
    SectionStats(
      totalStudyTimeSeconds: totalTime,
      reviewsDue: reviewsDue,
      flashcardCount: flashcards,
      completedTopics: completed,
      totalTopics: topics.length,
      progress: topics.isEmpty ? 0.0 : (completed / topics.length),
    ),
  );
});
