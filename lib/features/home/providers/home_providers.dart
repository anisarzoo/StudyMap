import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../data/models/study_recommendation.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/topic_repository.dart';

final dueReviewsCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();
  return repo.watchDueSchedulesCount(asOf: now);
});

final dueFlashcardsCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();
  return repo.watchDueFlashcardsCount(asOf: now);
});

final _dueSchedulesStreamProvider = StreamProvider((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();
  return repo.watchDueSchedules(asOf: now);
});

final _dueFlashcardsStreamProvider = StreamProvider((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();
  return repo.watchDueFlashcards(asOf: now);
});

final _inProgressTopicsStreamProvider = StreamProvider((ref) {
  return ref.watch(topicRepositoryProvider).watchInProgressTopics();
});

final _mostRecentCompletedSessionProvider = StreamProvider((ref) {
  return ref.watch(studySessionRepositoryProvider).watchMostRecentCompletedSession();
});

/// Reactive study recommendation ("What should I study right now?").
/// Automatically updates whenever due reviews, flashcards, topic statuses,
/// or completed sessions change.
final recommendationProvider = Provider<AsyncValue<StudyRecommendation?>>((ref) {
  final dueSchedulesAsync = ref.watch(_dueSchedulesStreamProvider);
  final dueFlashcardsAsync = ref.watch(_dueFlashcardsStreamProvider);
  final inProgressAsync = ref.watch(_inProgressTopicsStreamProvider);
  final recentSessionAsync = ref.watch(_mostRecentCompletedSessionProvider);

  if (dueSchedulesAsync.hasError) {
    return AsyncValue.error(
      dueSchedulesAsync.error!,
      dueSchedulesAsync.stackTrace!,
    );
  }
  if (dueSchedulesAsync.isLoading && !dueSchedulesAsync.hasValue) {
    return const AsyncValue.loading();
  }

  final dueSchedules = dueSchedulesAsync.valueOrNull ?? const [];
  if (dueSchedules.isNotEmpty) {
    return AsyncValue.data(
      StudyRecommendation(
        topicId: dueSchedules.first.topicId,
        activityName: StudyActivityType.revision.name,
        reason: 'REVIEW DUE',
      ),
    );
  }

  if (dueFlashcardsAsync.isLoading && !dueFlashcardsAsync.hasValue) {
    return const AsyncValue.loading();
  }
  final dueFlashcards = dueFlashcardsAsync.valueOrNull ?? const [];
  if (dueFlashcards.isNotEmpty) {
    return AsyncValue.data(
      StudyRecommendation(
        topicId: dueFlashcards.first.topicId,
        activityName: StudyActivityType.flashcards.name,
        reason: 'FLASHCARDS DUE',
      ),
    );
  }

  if (inProgressAsync.isLoading && !inProgressAsync.hasValue) {
    return const AsyncValue.loading();
  }
  final inProgress = inProgressAsync.valueOrNull ?? const [];
  if (inProgress.isNotEmpty) {
    return AsyncValue.data(
      StudyRecommendation(
        topicId: inProgress.first.id,
        activityName: StudyActivityType.reading.name,
        reason: 'CONTINUE LEARNING',
      ),
    );
  }

  if (recentSessionAsync.isLoading && !recentSessionAsync.hasValue) {
    return const AsyncValue.loading();
  }
  final recentSession = recentSessionAsync.valueOrNull;
  if (recentSession != null) {
    return AsyncValue.data(
      StudyRecommendation(
        topicId: recentSession.topicId,
        activityName: recentSession.activityType.name,
        reason: 'PICK UP WHERE YOU LEFT OFF',
      ),
    );
  }

  return const AsyncValue.data(null);
});

final todaySessionsProvider = StreamProvider<List<StudySession>>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  final today = ref.watch(currentLocalDateProvider).valueOrNull ??
      startOfLocalDay(DateTime.now());
  return repo.watchCompletedSessionsForDate(today);
});

final recentSessionsProvider = StreamProvider<List<StudySession>>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  return repo.watchRecentSessions(limit: 50);
});

final weeklySummariesProvider = StreamProvider<List<DailyStudySummary>>((ref) {
  final repo = ref.watch(dailySummaryRepositoryProvider);
  final today = ref.watch(currentLocalDateProvider).valueOrNull ??
      startOfLocalDay(DateTime.now());
  final startDate = addCalendarDays(today, -6);
  return repo.watchSummariesByDateRange(startDate);
});
