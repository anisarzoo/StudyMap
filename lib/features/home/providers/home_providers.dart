import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/study_session.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../data/repositories/daily_summary_repository.dart';

import '../../../data/models/study_recommendation.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../core/enums/study_activity_type.dart';

final recommendationProvider = FutureProvider<StudyRecommendation?>((ref) async {
  final reviewRepo = ref.watch(reviewScheduleRepositoryProvider);
  final flashcardRepo = ref.watch(flashcardRepositoryProvider);
  final topicRepo = ref.watch(topicRepositoryProvider);
  final sessionRepo = ref.watch(studySessionRepositoryProvider);

  // 1. Priority 1: Overdue Topic Reviews
  final dueSchedules = await reviewRepo.watchDueSchedules().first;
  if (dueSchedules.isNotEmpty) {
    final mostOverdue = dueSchedules.first;
    return StudyRecommendation(
      topicId: mostOverdue.topicId,
      activityName: StudyActivityType.revision.name,
      reason: 'REVIEW DUE',
    );
  }

  // 2. Priority 2: Due Flashcards
  final flashcardsDueCount = await flashcardRepo.watchDueFlashcardsCount().first;
  if (flashcardsDueCount > 0) {
    // Let's get the topics for due flashcards. 
    // For now, if there are ANY due flashcards, we can just fetch the first due flashcard and recommend its topic.
    final dueFlashcards = await flashcardRepo.watchDueFlashcards().first;
    if (dueFlashcards.isNotEmpty) {
      return StudyRecommendation(
        topicId: dueFlashcards.first.topicId,
        activityName: StudyActivityType.flashcards.name,
        reason: 'FLASHCARDS DUE',
      );
    }
  }

  // 3. Priority 3: In-Progress Topics
  final inProgressTopics = await topicRepo.getInProgressTopics();
  if (inProgressTopics.isNotEmpty) {
    // Pick the most recently updated in-progress topic
    return StudyRecommendation(
      topicId: inProgressTopics.first.id,
      activityName: StudyActivityType.reading.name, // Or a generic 'continue' activity
      reason: 'CONTINUE LEARNING',
    );
  }

  // 4. Fallback: Most recently studied topic
  final recentSession = await sessionRepo.getMostRecentSession();
  if (recentSession != null) {
    return StudyRecommendation(
      topicId: recentSession.topicId,
      activityName: recentSession.activityType.name,
      reason: 'PICK UP WHERE YOU LEFT OFF',
    );
  }

  return null;
});

final todaySessionsProvider = FutureProvider<List<StudySession>>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  return repo.getCompletedSessionsForDate(DateTime.now());
});

final recentSessionsProvider = FutureProvider<List<StudySession>>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  return repo.getRecentSessions(limit: 50);
});

final weeklySummariesProvider = StreamProvider<List<DailyStudySummary>>((ref) {
  final repo = ref.watch(dailySummaryRepositoryProvider);
  final startDate = DateTime.now().subtract(const Duration(days: 6));
  return repo.watchSummariesByDateRange(startDate);
});

final dueReviewsCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  return repo.watchDueSchedulesCount();
});

final dueFlashcardsCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchDueFlashcardsCount();
});
