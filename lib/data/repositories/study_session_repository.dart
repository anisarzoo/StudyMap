import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/review_stage.dart';
import '../../core/enums/study_activity_type.dart';
import '../../core/enums/study_session_status.dart';
import '../../core/enums/topic_status.dart';
import '../../core/utils/date_utils.dart';
import '../../features/reviews/services/review_service.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/section.dart' as domain_sec;
import '../models/study_session.dart' as domain;
import '../models/study_session_with_context.dart';
import '../models/subject.dart' as domain_sub;
import '../models/topic.dart' as domain_topic;
import 'review_schedule_repository.dart';

final studySessionRepositoryProvider = Provider<StudySessionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final reviewRepo = ref.watch(reviewScheduleRepositoryProvider);
  final reviewService = ref.watch(reviewServiceProvider);
  return StudySessionRepository(db, reviewRepo, reviewService);
});

class StudySessionRepository {
  final AppDatabase _db;
  final ReviewScheduleRepository _reviewRepo;
  final ReviewService _reviewService;
  final _uuid = const Uuid();

  StudySessionRepository(this._db, this._reviewRepo, this._reviewService);

  domain.StudySession _mapRowToDomain(StudySession row) {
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
      targetDurationSeconds: row.targetDurationSeconds,
    );
  }

  StudySessionWithContext _mapJoinedRow(drift.TypedResult row) {
    final s = row.readTable(_db.studySessions);
    final sub = row.readTable(_db.subjects);
    final sec = row.readTable(_db.sections);
    final top = row.readTable(_db.topics);
    return StudySessionWithContext(
      session: _mapRowToDomain(s),
      subject: domain_sub.Subject(
        id: sub.id,
        name: sub.name,
        colorIndex: sub.colorIndex,
        iconName: sub.iconName,
        sortOrder: sub.sortOrder,
        isArchived: sub.isArchived,
        createdAt: sub.createdAt,
        updatedAt: sub.updatedAt,
      ),
      section: domain_sec.Section(
        id: sec.id,
        subjectId: sec.subjectId,
        name: sec.name,
        sortOrder: sec.sortOrder,
        createdAt: sec.createdAt,
        updatedAt: sec.updatedAt,
      ),
      topic: domain_topic.Topic(
        id: top.id,
        sectionId: top.sectionId,
        parentTopicId: top.parentTopicId,
        name: top.name,
        status: TopicStatus.values[top.status],
        notes: top.notes,
        sortOrder: top.sortOrder,
        createdAt: top.createdAt,
        updatedAt: top.updatedAt,
      ),
    );
  }

  Future<domain.StudySession> createSession({
    required String subjectId,
    required String sectionId,
    required String topicId,
    required StudyActivityType activityType,
    int? targetDurationSeconds,
  }) async {
    final now = nowUtc();
    final session = domain.StudySession(
      id: _uuid.v4(),
      subjectId: subjectId,
      sectionId: sectionId,
      topicId: topicId,
      activityType: activityType,
      status: StudySessionStatus.active,
      startedAt: now,
      totalPausedDurationSeconds: 0,
      targetDurationSeconds: targetDurationSeconds,
      createdAt: now,
    );

    await _db.transaction(() async {
      await (_db.update(_db.studySessions)
            ..where((t) =>
                t.status.equals(StudySessionStatus.active.index) |
                t.status.equals(StudySessionStatus.paused.index)))
          .write(
        StudySessionsCompanion(
          status: drift.Value(StudySessionStatus.cancelled.index),
          endedAt: drift.Value(now),
        ),
      );

      await _db.into(_db.studySessions).insert(StudySessionsCompanion.insert(
            id: session.id,
            subjectId: session.subjectId,
            sectionId: session.sectionId,
            topicId: session.topicId,
            activityType: session.activityType.index,
            status: session.status.index,
            startedAt: session.startedAt,
            targetDurationSeconds: drift.Value(session.targetDurationSeconds),
            createdAt: session.createdAt,
          ));
    });

    return session;
  }

  Future<domain.StudySession?> getActiveSession() async {
    final rows = await (_db.select(_db.studySessions)
          ..where((t) =>
              t.status.equals(StudySessionStatus.active.index) |
              t.status.equals(StudySessionStatus.paused.index))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.startedAt, mode: drift.OrderingMode.desc)
          ])
          ..limit(1))
        .get();

    if (rows.isEmpty) return null;
    return _mapRowToDomain(rows.first);
  }

  Future<domain.StudySession?> getMostRecentSession() async {
    final query = _db.select(_db.studySessions).join([
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.studySessions.subjectId)),
    ])
      ..where(_db.studySessions.status.equals(StudySessionStatus.completed.index) &
          _db.subjects.isArchived.equals(false))
      ..orderBy([
        drift.OrderingTerm(
            expression: _db.studySessions.endedAt, mode: drift.OrderingMode.desc)
      ])
      ..limit(1);

    final rows = await query.get();
    if (rows.isEmpty) return null;
    return _mapRowToDomain(rows.first.readTable(_db.studySessions));
  }

  Stream<domain.StudySession?> watchMostRecentCompletedSession() {
    final query = _db.select(_db.studySessions).join([
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.studySessions.subjectId)),
    ])
      ..where(_db.studySessions.status.equals(StudySessionStatus.completed.index) &
          _db.subjects.isArchived.equals(false))
      ..orderBy([
        drift.OrderingTerm(
            expression: _db.studySessions.endedAt, mode: drift.OrderingMode.desc)
      ])
      ..limit(1);

    return query.watch().map((rows) {
      if (rows.isEmpty) return null;
      return _mapRowToDomain(rows.first.readTable(_db.studySessions));
    });
  }

  /// Single joined Drift query for Recent Sessions screen (eliminates N+1 lookups).
  Stream<List<StudySessionWithContext>> watchRecentSessionsWithContext({
    int limit = 50,
  }) {
    final query = _db.select(_db.studySessions).join([
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.studySessions.subjectId)),
      drift.innerJoin(
          _db.sections, _db.sections.id.equalsExp(_db.studySessions.sectionId)),
      drift.innerJoin(
          _db.topics, _db.topics.id.equalsExp(_db.studySessions.topicId)),
    ])
      ..where(_db.studySessions.status.equals(StudySessionStatus.completed.index))
      ..orderBy([
        drift.OrderingTerm(
            expression: _db.studySessions.endedAt, mode: drift.OrderingMode.desc)
      ])
      ..limit(limit);

    return query.watch().map((rows) => rows.map(_mapJoinedRow).toList());
  }

  /// Single joined Drift query for Home screen today's sessions.
  Stream<List<StudySessionWithContext>> watchCompletedSessionsForDateWithContext(
      DateTime date) {
    final startOfDay = startOfLocalDay(date).toUtc();
    final endOfDay = addCalendarDays(startOfLocalDay(date), 1).toUtc();

    final query = _db.select(_db.studySessions).join([
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.studySessions.subjectId)),
      drift.innerJoin(
          _db.sections, _db.sections.id.equalsExp(_db.studySessions.sectionId)),
      drift.innerJoin(
          _db.topics, _db.topics.id.equalsExp(_db.studySessions.topicId)),
    ])
      ..where(_db.studySessions.status.equals(StudySessionStatus.completed.index) &
          _db.studySessions.endedAt.isBiggerOrEqualValue(startOfDay) &
          _db.studySessions.endedAt.isSmallerThanValue(endOfDay))
      ..orderBy([
        drift.OrderingTerm(
            expression: _db.studySessions.endedAt, mode: drift.OrderingMode.desc)
      ]);

    return query.watch().map((rows) => rows.map(_mapJoinedRow).toList());
  }

  Future<List<domain.StudySession>> getRecentSessions({int limit = 50}) async {
    final rows = await (_db.select(_db.studySessions)
          ..where((tbl) => tbl.status.equals(StudySessionStatus.completed.index))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.endedAt, mode: drift.OrderingMode.desc)
          ])
          ..limit(limit))
        .get();

    return rows.map(_mapRowToDomain).toList();
  }

  Stream<List<domain.StudySession>> watchRecentSessions({int limit = 50}) {
    return (_db.select(_db.studySessions)
          ..where((tbl) => tbl.status.equals(StudySessionStatus.completed.index))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.endedAt, mode: drift.OrderingMode.desc)
          ])
          ..limit(limit))
        .watch()
        .map((rows) => rows.map(_mapRowToDomain).toList());
  }

  Future<List<domain.StudySession>> getCompletedSessionsForDate(
      DateTime date) async {
    final startOfDay = startOfLocalDay(date).toUtc();
    final endOfDay = addCalendarDays(startOfLocalDay(date), 1).toUtc();

    final rows = await (_db.select(_db.studySessions)
          ..where((t) => t.status.equals(StudySessionStatus.completed.index))
          ..where((t) =>
              t.endedAt.isBiggerOrEqualValue(startOfDay) &
              t.endedAt.isSmallerThanValue(endOfDay))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.endedAt, mode: drift.OrderingMode.desc)
          ]))
        .get();

    return rows.map(_mapRowToDomain).toList();
  }

  Stream<List<domain.StudySession>> watchCompletedSessionsForDate(DateTime date) {
    final startOfDay = startOfLocalDay(date).toUtc();
    final endOfDay = addCalendarDays(startOfLocalDay(date), 1).toUtc();

    return (_db.select(_db.studySessions)
          ..where((t) => t.status.equals(StudySessionStatus.completed.index))
          ..where((t) =>
              t.endedAt.isBiggerOrEqualValue(startOfDay) &
              t.endedAt.isSmallerThanValue(endOfDay))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.endedAt, mode: drift.OrderingMode.desc)
          ]))
        .watch()
        .map((rows) => rows.map(_mapRowToDomain).toList());
  }

  Future<List<domain.StudySession>> getCompletedSessionsByDateRange(
      DateTime? startDate) async {
    var query = _db.select(_db.studySessions)
      ..where((t) => t.status.equals(StudySessionStatus.completed.index));

    if (startDate != null) {
      final startOfDay = startOfLocalDay(startDate).toUtc();
      query = query..where((t) => t.endedAt.isBiggerOrEqualValue(startOfDay));
    }

    query = query
      ..orderBy([
        (t) => drift.OrderingTerm(
            expression: t.endedAt, mode: drift.OrderingMode.desc)
      ]);

    final rows = await query.get();
    return rows.map(_mapRowToDomain).toList();
  }

  Stream<List<domain.StudySession>> watchCompletedSessionsByDateRange(
      DateTime? startDate) {
    var query = _db.select(_db.studySessions)
      ..where((t) => t.status.equals(StudySessionStatus.completed.index));

    if (startDate != null) {
      final startOfDay = startOfLocalDay(startDate).toUtc();
      query = query..where((t) => t.endedAt.isBiggerOrEqualValue(startOfDay));
    }

    query = query
      ..orderBy([
        (t) => drift.OrderingTerm(
            expression: t.endedAt, mode: drift.OrderingMode.desc)
      ]);

    return query.watch().map((rows) => rows.map(_mapRowToDomain).toList());
  }

  Stream<List<domain.StudySession>> watchCompletedSessionsForTopic(
      String topicId) {
    return (_db.select(_db.studySessions)
          ..where((t) => t.status.equals(StudySessionStatus.completed.index))
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.endedAt, mode: drift.OrderingMode.desc)
          ]))
        .watch()
        .map((rows) => rows.map(_mapRowToDomain).toList());
  }

  Future<void> updateSession(domain.StudySession session) async {
    await (_db.update(_db.studySessions)
          ..where((t) => t.id.equals(session.id)))
        .write(
      StudySessionsCompanion(
        subjectId: drift.Value(session.subjectId),
        sectionId: drift.Value(session.sectionId),
        topicId: drift.Value(session.topicId),
        activityType: drift.Value(session.activityType.index),
        status: drift.Value(session.status.index),
        pausedAt: drift.Value(session.pausedAt?.toUtc()),
        endedAt: drift.Value(session.endedAt?.toUtc()),
        totalPausedDurationSeconds:
            drift.Value(session.totalPausedDurationSeconds),
        targetDurationSeconds: drift.Value(session.targetDurationSeconds),
      ),
    );
  }

  Future<domain.StudySession> completeSession(
    domain.StudySession session, {
    DateTime? endedAtOverride,
  }) async {
    final now = (endedAtOverride ?? nowUtc()).toUtc();

    var totalPaused = session.totalPausedDurationSeconds;
    if (session.status == StudySessionStatus.paused && session.pausedAt != null) {
      final extraPaused = now.difference(session.pausedAt!).inSeconds;
      if (extraPaused > 0) {
        totalPaused += extraPaused;
      }
    }

    final updated = session.copyWith(
      status: StudySessionStatus.completed,
      pausedAt: null,
      endedAt: now,
      totalPausedDurationSeconds: totalPaused,
    );

    final activeDurationSeconds = updated.effectiveDurationSeconds();

    await _db.transaction(() async {
      await (_db.update(_db.studySessions)
            ..where((t) => t.id.equals(updated.id)))
          .write(
        StudySessionsCompanion(
          status: drift.Value(updated.status.index),
          pausedAt: const drift.Value(null),
          endedAt: drift.Value(updated.endedAt),
          totalPausedDurationSeconds:
              drift.Value(updated.totalPausedDurationSeconds),
          targetDurationSeconds: drift.Value(updated.targetDurationSeconds),
        ),
      );

      if (updated.activityType == StudyActivityType.revision) {
        final schedule = await _reviewRepo.getScheduleForTopic(updated.topicId);
        if (schedule != null) {
          final isFinal = _reviewService.isFinalStage(schedule.currentStage);
          final nextStage = _reviewService.getNextStage(schedule.currentStage);
          final nextDate = _reviewService.calculateAnchoredNextReviewDate(
            anchorDate: schedule.anchorDate,
            completedAt: now,
            nextStage: nextStage,
          );
          await _reviewRepo.completeReview(
            schedule: schedule,
            completedAt: now,
            durationSeconds: activeDurationSeconds,
            nextStage: nextStage,
            nextReviewDate: nextDate,
            markCompleted: isFinal,
          );
        } else {
          final nextReview =
              _reviewService.calculateNextReviewDate(now, ReviewStage.oneDay);
          await _reviewRepo.createOrUpdateSchedule(
            topicId: updated.topicId,
            nextReviewDate: nextReview,
            anchorDate: now,
          );
        }
      } else {
        final nextReview =
            _reviewService.calculateNextReviewDate(now, ReviewStage.oneDay);
        await _reviewRepo.createOrUpdateSchedule(
          topicId: updated.topicId,
          nextReviewDate: nextReview,
          anchorDate: now,
        );
      }
    });

    return updated;
  }
}
