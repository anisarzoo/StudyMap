import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/study_session.dart' as domain;
import '../../core/enums/study_session_status.dart';
import '../../core/enums/study_activity_type.dart';
import '../database/database_provider.dart';
import 'daily_summary_repository.dart';
import 'review_schedule_repository.dart';
import '../../features/reviews/services/review_service.dart';
import '../../core/enums/review_stage.dart';

final studySessionRepositoryProvider = Provider<StudySessionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final summaryRepo = ref.watch(dailySummaryRepositoryProvider);
  final reviewRepo = ref.watch(reviewScheduleRepositoryProvider);
  final reviewService = ref.watch(reviewServiceProvider);
  return StudySessionRepository(db, summaryRepo, reviewRepo, reviewService);
});

class StudySessionRepository {
  final AppDatabase _db;
  final DailySummaryRepository _summaryRepo;
  final ReviewScheduleRepository _reviewRepo;
  final ReviewService _reviewService;
  final _uuid = const Uuid();

  StudySessionRepository(this._db, this._summaryRepo, this._reviewRepo, this._reviewService);

  Future<domain.StudySession> createSession({
    required String subjectId,
    required String sectionId,
    required String topicId,
    required StudyActivityType activityType,
  }) async {
    final now = DateTime.now();
    final session = domain.StudySession(
      id: _uuid.v4(),
      subjectId: subjectId,
      sectionId: sectionId,
      topicId: topicId,
      activityType: activityType,
      status: StudySessionStatus.active,
      startedAt: now,
      createdAt: now,
    );

    await _db.into(_db.studySessions).insert(StudySessionsCompanion.insert(
          id: session.id,
          subjectId: session.subjectId,
          sectionId: session.sectionId,
          topicId: session.topicId,
          activityType: session.activityType.index,
          status: session.status.index,
          startedAt: session.startedAt,
          createdAt: session.createdAt,
        ));

    return session;
  }

  Future<domain.StudySession?> getActiveSession() async {
    final row = await (_db.select(_db.studySessions)
          ..where((t) =>
              t.status.equals(StudySessionStatus.active.index) |
              t.status.equals(StudySessionStatus.paused.index)))
        .getSingleOrNull();

    if (row == null) return null;

    return domain.StudySession(
      id: row.id,
      subjectId: row.subjectId,
      sectionId: row.sectionId,
      topicId: row.topicId,
      activityType: StudyActivityType.values[row.activityType],
      status: StudySessionStatus.values[row.status],
      startedAt: row.startedAt,
      pausedAt: row.pausedAt,
      endedAt: row.endedAt,
      totalPausedDurationSeconds: row.totalPausedDurationSeconds,
      createdAt: row.createdAt,
    );
  }

  Future<void> updateSession(domain.StudySession session) async {
    await _db.update(_db.studySessions).replace(StudySessionsCompanion.insert(
          id: session.id,
          subjectId: session.subjectId,
          sectionId: session.sectionId,
          topicId: session.topicId,
          activityType: session.activityType.index,
          status: session.status.index,
          startedAt: session.startedAt,
          createdAt: session.createdAt,
          pausedAt: drift.Value(session.pausedAt),
          endedAt: drift.Value(session.endedAt),
          totalPausedDurationSeconds: drift.Value(session.totalPausedDurationSeconds),
        ));
  }

  Future<void> completeSession(domain.StudySession session) async {
    final now = DateTime.now();
    final updated = session.copyWith(
      status: StudySessionStatus.completed,
      endedAt: now,
    );
    await _db.update(_db.studySessions).replace(StudySessionsCompanion.insert(
          id: updated.id,
          subjectId: updated.subjectId,
          sectionId: updated.sectionId,
          topicId: updated.topicId,
          activityType: updated.activityType.index,
          status: updated.status.index,
          startedAt: updated.startedAt,
          endedAt: drift.Value(updated.endedAt),
          createdAt: updated.createdAt,
          pausedAt: drift.Value(updated.pausedAt),
          totalPausedDurationSeconds: drift.Value(updated.totalPausedDurationSeconds),
        ));
        
    // 1. Add study time to analytics
    final durationSeconds = updated.endedAt!.difference(updated.startedAt).inSeconds;
    await _summaryRepo.addStudyTime(updated.endedAt!, durationSeconds);
    
    // 2. Schedule a review for this topic
    final nextReview = _reviewService.calculateNextReviewDate(updated.endedAt!, ReviewStage.oneDay);
    await _reviewRepo.createOrUpdateSchedule(
      topicId: updated.topicId, 
      nextReviewDate: nextReview,
    );
  }
}
