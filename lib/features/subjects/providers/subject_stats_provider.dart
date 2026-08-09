import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/section_repository.dart';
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

final subjectStatsProvider = FutureProvider.family<SubjectStats, String>((ref, subjectId) async {
  final sectionRepo = ref.read(sectionRepositoryProvider);
  
  final sections = await sectionRepo.getSectionsBySubject(subjectId);
  
  int totalTime = 0;
  int reviewsDue = 0;
  int flashcards = 0;
  int completed = 0;
  int totalTops = 0;

  for (final section in sections) {
    try {
      final stats = await ref.read(sectionStatsProvider(section.id).future);
      totalTime += stats.totalStudyTimeSeconds;
      reviewsDue += stats.reviewsDue;
      flashcards += stats.flashcardCount;
      completed += stats.completedTopics;
      totalTops += stats.totalTopics;
    } catch (e) {
      // Ignore errors for individual sections
    }
  }

  return SubjectStats(
    totalStudyTimeSeconds: totalTime,
    reviewsDue: reviewsDue,
    flashcardCount: flashcards,
    completedTopics: completed,
    totalTopics: totalTops,
    progress: totalTops == 0 ? 0.0 : (completed / totalTops),
  );
});
