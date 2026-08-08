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
        .map((rows) => rows.map((row) => domain.ReviewSchedule(
              id: row.id,
              topicId: row.topicId,
              anchorDate: row.anchorDate,
              currentStage: ReviewStage.values[row.currentStage],
              nextReviewDate: row.nextReviewDate,
              status: ReviewStatus.values[row.status],
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
            )).toList());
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

  Future<void> advanceSchedule(String scheduleId, ReviewStage newStage, DateTime nextReviewDate) async {
    await (_db.update(_db.reviewSchedules)..where((t) => t.id.equals(scheduleId))).write(
      ReviewSchedulesCompanion(
        currentStage: drift.Value(newStage.index),
        nextReviewDate: drift.Value(nextReviewDate),
        updatedAt: drift.Value(DateTime.now()),
      ),
    );
  }
}
