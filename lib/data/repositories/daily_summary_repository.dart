import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/daily_study_summary.dart' as domain;
import '../database/database_provider.dart';

final dailySummaryRepositoryProvider = Provider<DailySummaryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return DailySummaryRepository(db);
});

final todaySummaryProvider = StreamProvider<domain.DailyStudySummary?>((ref) {
  final repo = ref.watch(dailySummaryRepositoryProvider);
  return repo.watchSummary(DateTime.now());
});

class DailySummaryRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  DailySummaryRepository(this._db);

  Stream<domain.DailyStudySummary?> watchSummary(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    return (_db.select(_db.dailyStudySummaries)
          ..where((t) => t.date.equals(startOfDay)))
        .watchSingleOrNull()
        .map((row) => row == null
            ? null
            : domain.DailyStudySummary(
                id: row.id,
                date: row.date,
                totalStudySeconds: row.totalStudySeconds,
                sessionsCompleted: row.sessionsCompleted,
                flashcardsReviewed: row.flashcardsReviewed,
              ));
  }

  Stream<List<domain.DailyStudySummary>> watchWeeklySummaries() {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 6));
    final startOfSevenDaysAgo = DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day);

    return (_db.select(_db.dailyStudySummaries)
          ..where((t) => t.date.isBiggerOrEqualValue(startOfSevenDaysAgo))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.date)]))
        .watch()
        .map((rows) => rows.map((row) => domain.DailyStudySummary(
              id: row.id,
              date: row.date,
              totalStudySeconds: row.totalStudySeconds,
              sessionsCompleted: row.sessionsCompleted,
              flashcardsReviewed: row.flashcardsReviewed,
            )).toList());
  }

  Stream<List<domain.DailyStudySummary>> watchSummariesByDateRange(DateTime? startDate) {
    var query = _db.select(_db.dailyStudySummaries);
    if (startDate != null) {
      final start = DateTime(startDate.year, startDate.month, startDate.day);
      query = query..where((t) => t.date.isBiggerOrEqualValue(start));
    }
    query = query..orderBy([(t) => drift.OrderingTerm(expression: t.date)]);
    
    return query.watch().map((rows) => rows.map((row) => domain.DailyStudySummary(
          id: row.id,
          date: row.date,
          totalStudySeconds: row.totalStudySeconds,
          sessionsCompleted: row.sessionsCompleted,
          flashcardsReviewed: row.flashcardsReviewed,
        )).toList());
  }

  Future<void> addStudyTime(DateTime date, int seconds) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    
    final existing = await (_db.select(_db.dailyStudySummaries)
          ..where((t) => t.date.equals(startOfDay)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.dailyStudySummaries).insert(DailyStudySummariesCompanion.insert(
            id: _uuid.v4(),
            date: startOfDay,
            totalStudySeconds: drift.Value(seconds),
            sessionsCompleted: const drift.Value(1),
            flashcardsReviewed: const drift.Value(0),
          ));
    } else {
      await (_db.update(_db.dailyStudySummaries)
            ..where((t) => t.id.equals(existing.id)))
          .write(
        DailyStudySummariesCompanion(
          totalStudySeconds: drift.Value<int>(existing.totalStudySeconds + seconds),
          sessionsCompleted: drift.Value<int>(existing.sessionsCompleted + 1),
        ),
      );
    }
  }
}
