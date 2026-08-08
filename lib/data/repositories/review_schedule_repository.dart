import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/review_schedule.dart' as domain;
import '../../core/enums/review_stage.dart';
import '../../core/enums/review_status.dart';
import '../database/database_provider.dart';

final reviewScheduleRepositoryProvider = Provider<ReviewScheduleRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ReviewScheduleRepository(db);
});

class ReviewScheduleRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  ReviewScheduleRepository(this._db);

  Stream<List<domain.ReviewSchedule>> watchDueSchedules() {
    return (_db.select(_db.reviewSchedules)
          ..where((tbl) => tbl.status.equals(ReviewStatus.scheduled.index))
          ..where((tbl) => tbl.nextReviewDate.isSmallerOrEqualValue(DateTime.now()))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.nextReviewDate)]))
        .watch()
        .map((rows) => rows.map((row) => _mapToDomain(row)).toList());
  }

  Stream<List<domain.ReviewSchedule>> watchAllActiveSchedules() {
    return (_db.select(_db.reviewSchedules)
          ..where((tbl) => tbl.status.equals(ReviewStatus.scheduled.index))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.nextReviewDate)]))
        .watch()
        .map((rows) => rows.map((row) => _mapToDomain(row)).toList());
  }

  domain.ReviewSchedule _mapToDomain(ReviewSchedule row) {
    List<ReviewStage> completed = [];
    try {
      final List<dynamic> jsonList = jsonDecode(row.completedStages);
      completed = jsonList.map((e) => ReviewStage.values[e as int]).toList();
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

  Stream<int> watchDueSchedulesCount() {
    final countExp = _db.reviewSchedules.id.count();
    final query = _db.selectOnly(_db.reviewSchedules)
      ..addColumns([countExp])
      ..where(_db.reviewSchedules.status.equals(ReviewStatus.scheduled.index))
      ..where(_db.reviewSchedules.nextReviewDate.isSmallerOrEqualValue(DateTime.now()));
      
    return query.watch().map((rows) {
      if (rows.isEmpty) return 0;
      return rows.first.read(countExp) ?? 0;
    });
  }

  Future<void> createOrUpdateSchedule({
    required String topicId,
    required DateTime nextReviewDate,
  }) async {
    final now = DateTime.now();
    // Check if exists
    final existing = await (_db.select(_db.reviewSchedules)..where((t) => t.topicId.equals(topicId))).getSingleOrNull();

    if (existing == null) {
      final schedule = domain.ReviewSchedule(
        id: _uuid.v4(),
        topicId: topicId,
        anchorDate: now,
        currentStage: ReviewStage.oneDay,
        nextReviewDate: nextReviewDate,
        createdAt: now,
        updatedAt: now,
      );

      await _db.into(_db.reviewSchedules).insert(ReviewSchedulesCompanion.insert(
            id: schedule.id,
            topicId: schedule.topicId,
            anchorDate: schedule.anchorDate,
            currentStage: schedule.currentStage.index,
            nextReviewDate: schedule.nextReviewDate,
            completedStages: '[]', // Empty JSON array string
            status: schedule.status.index,
            createdAt: schedule.createdAt,
            updatedAt: schedule.updatedAt,
          ));
    }
  }

  Future<domain.ReviewSchedule?> getScheduleForTopic(String topicId) async {
    final row = await (_db.select(_db.reviewSchedules)..where((t) => t.topicId.equals(topicId))).getSingleOrNull();
    if (row == null) return null;
    return _mapToDomain(row);
  }

  Future<void> advanceSchedule(String scheduleId, ReviewStage oldStage, ReviewStage newStage, DateTime nextReviewDate) async {
    final row = await (_db.select(_db.reviewSchedules)..where((t) => t.id.equals(scheduleId))).getSingleOrNull();
    if (row == null) return;

    List<int> completed = [];
    try {
      completed = List<int>.from(jsonDecode(row.completedStages));
    } catch (_) {}
    
    if (!completed.contains(oldStage.index)) {
      completed.add(oldStage.index);
    }

    await (_db.update(_db.reviewSchedules)..where((t) => t.id.equals(scheduleId))).write(
      ReviewSchedulesCompanion(
        currentStage: drift.Value(newStage.index),
        nextReviewDate: drift.Value(nextReviewDate),
        completedStages: drift.Value(jsonEncode(completed)),
        updatedAt: drift.Value(DateTime.now()),
      ),
    );
  }
}
