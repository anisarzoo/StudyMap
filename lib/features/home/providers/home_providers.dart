import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/study_session.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/flashcard_repository.dart';

final nextUpSessionProvider = FutureProvider<StudySession?>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  return repo.getMostRecentSession();
});

final todaySessionsProvider = FutureProvider<List<StudySession>>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  return repo.getCompletedSessionsForDate(DateTime.now());
});

final dueReviewsCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  return repo.watchDueSchedulesCount();
});

final dueFlashcardsCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchDueFlashcardsCount();
});
