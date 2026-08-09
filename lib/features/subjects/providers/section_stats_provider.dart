import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../topics/providers/topic_stats_provider.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/enums/review_status.dart';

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

final sectionStatsProvider = FutureProvider.family<SectionStats, String>((ref, sectionId) async {
  final topicRepo = ref.read(topicRepositoryProvider);
  
  final topics = await topicRepo.getTopicsBySection(sectionId);
  
  int totalTime = 0;
  int reviewsDue = 0;
  int flashcards = 0;
  int completed = 0;

  for (final topic in topics) {
    try {
      final stats = await ref.read(topicStatsProvider(topic.id).future);
      totalTime += stats.totalStudyTimeSeconds;
      flashcards += stats.flashcardCount;
      if (stats.reviewSchedule != null && 
          stats.reviewSchedule!.status == ReviewStatus.scheduled && 
          stats.reviewSchedule!.nextReviewDate.isBefore(DateTime.now())) {
        reviewsDue++;
      }
      if (stats.status == TopicStatus.completed) {
        completed++;
      }
    } catch (e) {
      // Ignore errors for individual topics
    }
  }

  return SectionStats(
    totalStudyTimeSeconds: totalTime,
    reviewsDue: reviewsDue,
    flashcardCount: flashcards,
    completedTopics: completed,
    totalTopics: topics.length,
    progress: topics.isEmpty ? 0.0 : (completed / topics.length),
  );
});
