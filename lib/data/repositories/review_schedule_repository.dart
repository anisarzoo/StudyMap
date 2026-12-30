import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/review_stage.dart';
import '../../core/enums/review_status.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/review_attempt.dart' as domain_attempt;
import '../models/review_schedule.dart' as domain;

final reviewScheduleRepositoryProvider =
    Provider<ReviewScheduleRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ReviewScheduleRepository(db);
});

final topicReviewAttemptsProvider =
    StreamProvider.family<List<domain_attempt.ReviewAttempt>, String>(
        (ref, topicId) {
  return ref
      .watch(reviewScheduleRepositoryProvider)
      .watchAttemptsForTopic(topicId);
});

class ReviewScheduleRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  ReviewScheduleRepository(this._db);

  Stream<List<domain.ReviewSchedule>> watchAllActiveSchedules() {
    final query = _db.select(_db.reviewSchedules).join([
      drift.innerJoin(
          _db.topics, _db.topics.id.equalsExp(_db.reviewSchedules.topicId)),
      drift.innerJoin(
          _db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
      ..where(_db.reviewSchedules.status.equals(ReviewStatus.scheduled.index) &
          _db.subjects.isArchived.equals(false))
      ..orderBy([
        drift.OrderingTerm(expression: _db.reviewSchedules.nextReviewDate)
      ]);

    return query.watch().map((rows) => rows
        .map((row) => _mapToDomain(row.readTable(_db.reviewSchedules)))
        .toList());
  }

  Stream<List<domain.ReviewSchedule>> watchDueSchedules({DateTime? asOf}) {
    return watchAllActiveSchedules().map((schedules) {
      final cutoff = asOf ?? DateTime.now();
      return schedules
          .where((s) => !s.nextReviewDate.isAfter(cutoff))
          .toList();
    });
  }

  Stream<int> watchDueSchedulesCount({DateTime? asOf}) {
    return watchDueSchedules(asOf: asOf).map((list) => list.length);
  }

  Stream<domain.ReviewSchedule?> watchScheduleForTopic(String topicId) {
    return (_db.select(_db.reviewSchedules)
          ..where((t) => t.topicId.equals(topicId)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapToDomain(row));
  }

  Stream<List<domain_attempt.ReviewAttempt>> watchAttemptsForTopic(
      String topicId) {
    return (_db.select(_db.reviewAttempts)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.completedAt, mode: drift.OrderingMode.desc)
          ]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => domain_attempt.ReviewAttempt(
                  id: r.id,
                  reviewScheduleId: r.reviewScheduleId,
                  topicId: r.topicId,
                  stage: ReviewStage.values[r.stage],
                  completedAt: r.completedAt,
                  durationSeconds: r.durationSeconds,
                ),
              )
              .toList(),
        );
  }

  domain.ReviewSchedule _mapToDomain(ReviewSchedule row) {
    List<ReviewStage> completed = [];
    try {
      final List<dynamic> jsonList = jsonDecode(row.completedStages);
      completed = jsonList
          .whereType<int>()
          .where((i) => i >= 0 && i < ReviewStage.values.length)
          .map((i) => ReviewStage.values[i])
          .toList();
    } catch (_) {}

    return domain.ReviewSchedule(
      id: row.id,
      topicId: row.topicId,
      anchorDate: row.anchorDate,
      currentStage: ReviewStage.values[row.currentStage],
      nextReviewDate: row.nextReviewDate,
      completedStages: completed,
      status: ReviewStatus.values[row.status],
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<void> createOrUpdateSchedule({
    required String topicId,
    required DateTime nextReviewDate,
    DateTime? anchorDate,
  }) async {
    final now = nowUtc();
    final effectiveAnchor = (anchorDate ?? now).toUtc();
    final effectiveNext = nextReviewDate.toUtc();
    final existing = await (_db.select(_db.reviewSchedules)
          ..where((t) => t.topicId.equals(topicId)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.reviewSchedules).insert(
            ReviewSchedulesCompanion.insert(
              id: _uuid.v4(),
              topicId: topicId,
              anchorDate: effectiveAnchor,
              currentStage: ReviewStage.oneDay.index,
              nextReviewDate: effectiveNext,
              completedStages: '[]',
              status: ReviewStatus.scheduled.index,
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else if (existing.status == ReviewStatus.completed.index ||
        existing.status == ReviewStatus.archived.index) {
      await (_db.update(_db.reviewSchedules)
            ..where((t) => t.id.equals(existing.id)))
          .write(
        ReviewSchedulesCompanion(
          anchorDate: drift.Value(effectiveAnchor),
          currentStage: drift.Value(ReviewStage.oneDay.index),
          nextReviewDate: drift.Value(effectiveNext),
          completedStages: const drift.Value('[]'),
          status: drift.Value(ReviewStatus.scheduled.index),
          updatedAt: drift.Value(now),
        ),
      );
    }
  }

  Future<void> pauseSchedule(String scheduleId) async {
    await (_db.update(_db.reviewSchedules)
          ..where((t) => t.id.equals(scheduleId)))
        .write(
      ReviewSchedulesCompanion(
        status: drift.Value(ReviewStatus.paused.index),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<void> resumeSchedule(String scheduleId) async {
    await (_db.update(_db.reviewSchedules)
          ..where((t) => t.id.equals(scheduleId)))
        .write(
      ReviewSchedulesCompanion(
        status: drift.Value(ReviewStatus.scheduled.index),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<void> rescheduleTo(String scheduleId, DateTime newLocalDate) async {
    final target = startOfLocalDay(newLocalDate).toUtc();
    await (_db.update(_db.reviewSchedules)
          ..where((t) => t.id.equals(scheduleId)))
        .write(
      ReviewSchedulesCompanion(
        nextReviewDate: drift.Value(target),
        status: drift.Value(ReviewStatus.scheduled.index),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<void> resetSchedule(String scheduleId) async {
    final now = nowUtc();
    final tomorrow = addCalendarDays(startOfLocalDay(now), 1).toUtc();
    await (_db.update(_db.reviewSchedules)
          ..where((t) => t.id.equals(scheduleId)))
        .write(
      ReviewSchedulesCompanion(
        anchorDate: drift.Value(now),
        currentStage: drift.Value(ReviewStage.oneDay.index),
        nextReviewDate: drift.Value(tomorrow),
        completedStages: const drift.Value('[]'),
        status: drift.Value(ReviewStatus.scheduled.index),
        updatedAt: drift.Value(now),
      ),
    );
  }

  Future<domain.ReviewSchedule?> getScheduleForTopic(String topicId) async {
    final row = await (_db.select(_db.reviewSchedules)
          ..where((t) => t.topicId.equals(topicId)))
        .getSingleOrNull();
    if (row == null) return null;
    return _mapToDomain(row);
  }

  Future<void> completeReview({
    required domain.ReviewSchedule schedule,
    required DateTime completedAt,
    required int durationSeconds,
    required ReviewStage nextStage,
    required DateTime nextReviewDate,
    required bool markCompleted,
  }) async {
    final completedUtc = completedAt.toUtc();
    final nextUtc = nextReviewDate.toUtc();

    await _db.transaction(() async {
      await _db.into(_db.reviewAttempts).insert(
            ReviewAttemptsCompanion.insert(
              id: _uuid.v4(),
              reviewScheduleId: schedule.id,
              topicId: schedule.topicId,
              stage: schedule.currentStage.index,
              completedAt: completedUtc,
              durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
            ),
          );

      final completed = <int>{
        ...schedule.completedStages.map((s) => s.index),
        schedule.currentStage.index,
      }.toList()
        ..sort();

      await (_db.update(_db.reviewSchedules)
            ..where((t) => t.id.equals(schedule.id)))
          .write(
        ReviewSchedulesCompanion(
          currentStage: drift.Value(nextStage.index),
          nextReviewDate: drift.Value(nextUtc),
          completedStages: drift.Value(jsonEncode(completed)),
          status: drift.Value(
            markCompleted
                ? ReviewStatus.completed.index
                : ReviewStatus.scheduled.index,
          ),
          updatedAt: drift.Value(completedUtc),
        ),
      );
    });
  }

  Future<void> advanceSchedule(
    String scheduleId,
    ReviewStage oldStage,
    ReviewStage newStage,
    DateTime nextReviewDate, {
    bool markCompleted = false,
  }) async {
    final row = await (_db.select(_db.reviewSchedules)
          ..where((t) => t.id.equals(scheduleId)))
        .getSingleOrNull();
    if (row == null) return;

    final schedule = _mapToDomain(row);
    await completeReview(
      schedule: schedule.copyWith(currentStage: oldStage),
      completedAt: nowUtc(),
      durationSeconds: 0,
      nextStage: newStage,
      nextReviewDate: nextReviewDate,
      markCompleted: markCompleted,
    );
  }
}
