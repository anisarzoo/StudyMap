import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'section_provider.dart';
import 'section_stats_provider.dart';

class SubjectStats {
  final int totalStudyTimeSeconds;
  final int reviewsDue;
  final int flashcardCount;
  final int completedTopics;
  final int totalTopics;
  final double progress;

  SubjectStats({
    required this.totalStudyTimeSeconds,
    required this.reviewsDue,
    required this.flashcardCount,
    required this.completedTopics,
    required this.totalTopics,
    required this.progress,
  });
}

/// Reactive subject statistics aggregated from child section streams.
final subjectStatsProvider =
    Provider.family<AsyncValue<SubjectStats>, String>((ref, subjectId) {
  final sectionsAsync = ref.watch(sectionsProvider(subjectId));

  if (sectionsAsync.hasError) {
    return AsyncValue.error(sectionsAsync.error!, sectionsAsync.stackTrace!);
  }
  if (sectionsAsync.isLoading && !sectionsAsync.hasValue) {
    return const AsyncValue.loading();
  }

  final sections = sectionsAsync.valueOrNull ?? const [];
  int totalTime = 0;
  int reviewsDue = 0;
  int flashcards = 0;
  int completed = 0;
  int totalTopics = 0;

  for (final section in sections) {
    final statsAsync = ref.watch(sectionStatsProvider(section.id));
    if (statsAsync.hasError) {
      return AsyncValue.error(statsAsync.error!, statsAsync.stackTrace!);
    }
    final stats = statsAsync.valueOrNull;
    if (stats == null) {
      return const AsyncValue.loading();
    }

    totalTime += stats.totalStudyTimeSeconds;
    reviewsDue += stats.reviewsDue;
    flashcards += stats.flashcardCount;
    completed += stats.completedTopics;
    totalTopics += stats.totalTopics;
  }

  return AsyncValue.data(
    SubjectStats(
      totalStudyTimeSeconds: totalTime,
      reviewsDue: reviewsDue,
      flashcardCount: flashcards,
      completedTopics: completed,
      totalTopics: totalTopics,
      progress: totalTopics == 0 ? 0.0 : (completed / totalTopics),
    ),
  );
});
