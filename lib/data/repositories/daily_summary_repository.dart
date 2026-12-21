import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/enums/study_activity_type.dart';
import '../../core/enums/study_session_status.dart';
import '../../core/providers/clock_provider.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/daily_study_summary.dart' as domain;
import '../models/study_session.dart' as domain_session;

final dailySummaryRepositoryProvider = Provider<DailySummaryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return DailySummaryRepository(db);
});

final todaySummaryProvider = StreamProvider<domain.DailyStudySummary?>((ref) {
  final repo = ref.watch(dailySummaryRepositoryProvider);
  final today = ref.watch(currentLocalDateProvider).valueOrNull ??
      startOfLocalDay(DateTime.now());
  return repo.watchSummary(today);
});

/// Single-source-of-truth daily analytics repository.
///
/// All daily summaries are derived reactively from completed `StudySessions`
/// (excluding paused duration) and `ReviewAttempts`, rather than maintaining
/// duplicate mutable counters that can drift.
class DailySummaryRepository {
  final AppDatabase _db;

  DailySummaryRepository(this._db);

  Stream<domain.DailyStudySummary?> watchSummary(DateTime date) {
    final dayStart = startOfLocalDay(date);
    final dayEnd = addCalendarDays(dayStart, 1);

    final sessionsStream = (_db.select(_db.studySessions)
          ..where((t) => t.status.equals(StudySessionStatus.completed.index))
          ..where((t) =>
              t.endedAt.isBiggerOrEqualValue(dayStart) &
              t.endedAt.isSmallerThanValue(dayEnd)))
        .watch();

    final reviewsStream = (_db.select(_db.reviewAttempts)
          ..where((t) =>
              t.completedAt.isBiggerOrEqualValue(dayStart) &
              t.completedAt.isSmallerThanValue(dayEnd)))
        .watch();

    return _combineTwo(sessionsStream, reviewsStream, (sessions, reviews) {
      if (sessions.isEmpty && reviews.isEmpty) {
        return null;
      }
      final aggregated = _aggregateByDay(sessions, reviews);
      return aggregated[dayStart];
    });
  }

  Stream<List<domain.DailyStudySummary>> watchWeeklySummaries() {
    final start = addCalendarDays(startOfLocalDay(DateTime.now()), -6);
    return watchSummariesByDateRange(start);
  }

  Stream<List<domain.DailyStudySummary>> watchSummariesByDateRange(
      DateTime? startDate) {
    final startDay = startDate != null ? startOfLocalDay(startDate) : null;

    var sessionsQuery = _db.select(_db.studySessions)
      ..where((t) => t.status.equals(StudySessionStatus.completed.index));
    if (startDay != null) {
      sessionsQuery = sessionsQuery
        ..where((t) => t.endedAt.isBiggerOrEqualValue(startDay));
    }

    var reviewsQuery = _db.select(_db.reviewAttempts);
    if (startDay != null) {
      reviewsQuery = reviewsQuery
        ..where((t) => t.completedAt.isBiggerOrEqualValue(startDay));
    }

    return _combineTwo(
      sessionsQuery.watch(),
      reviewsQuery.watch(),
      (sessions, reviews) {
        final byDay = _aggregateByDay(sessions, reviews);
        final list = byDay.values.toList()
          ..sort((a, b) => a.date.compareTo(b.date));
        return list;
      },
    );
  }

  Map<DateTime, domain.DailyStudySummary> _aggregateByDay(
    List<StudySession> sessions,
    List<ReviewAttempt> reviews,
  ) {
    final secondsByDay = <DateTime, int>{};
    final sessionsCountByDay = <DateTime, int>{};
    final topicsByDay = <DateTime, Set<String>>{};
    final reviewsCountByDay = <DateTime, int>{};

    for (final row in sessions) {
      final endedAt = row.endedAt;
      if (endedAt == null) continue;
      final day = startOfLocalDay(endedAt);

      final duration = domain_session.StudySessionX(
        domain_session.StudySession(
          id: row.id,
          subjectId: row.subjectId,
          sectionId: row.sectionId,
          topicId: row.topicId,
          activityType: _safeActivityType(row.activityType),
          status: StudySessionStatus.values[row.status],
          startedAt: row.startedAt,
          pausedAt: row.pausedAt,
          endedAt: row.endedAt,
          totalPausedDurationSeconds: row.totalPausedDurationSeconds,
          targetDurationSeconds: row.targetDurationSeconds,
          createdAt: row.createdAt,
        ),
      ).effectiveDurationSeconds();

      secondsByDay[day] = (secondsByDay[day] ?? 0) + duration;
      sessionsCountByDay[day] = (sessionsCountByDay[day] ?? 0) + 1;
      topicsByDay.putIfAbsent(day, () => <String>{}).add(row.topicId);
    }

    for (final review in reviews) {
      final day = startOfLocalDay(review.completedAt);
      reviewsCountByDay[day] = (reviewsCountByDay[day] ?? 0) + 1;
      topicsByDay.putIfAbsent(day, () => <String>{}).add(review.topicId);
    }

    final allDays = <DateTime>{
      ...secondsByDay.keys,
      ...reviewsCountByDay.keys,
    };

    return {
      for (final day in allDays)
        day: domain.DailyStudySummary(
          id: '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
          date: day,
          totalStudySeconds: secondsByDay[day] ?? 0,
          sessionsCompleted: sessionsCountByDay[day] ?? 0,
          topicsStudied: topicsByDay[day]?.length ?? 0,
          reviewsCompleted: reviewsCountByDay[day] ?? 0,
          flashcardsReviewed: 0,
        ),
    };
  }

  Stream<R> _combineTwo<A, B, R>(
    Stream<A> streamA,
    Stream<B> streamB,
    R Function(A a, B b) combiner,
  ) {
    final controller = StreamController<R>.broadcast();
    A? latestA;
    B? latestB;
    var hasA = false;
    var hasB = false;
    StreamSubscription<A>? subA;
    StreamSubscription<B>? subB;

    void emit() {
      if (hasA && hasB && !controller.isClosed) {
        controller.add(combiner(latestA as A, latestB as B));
      }
    }

    controller.onListen = () {
      subA = streamA.listen(
        (a) {
          latestA = a;
          hasA = true;
          emit();
        },
        onError: controller.addError,
      );
      subB = streamB.listen(
        (b) {
          latestB = b;
          hasB = true;
          emit();
        },
        onError: controller.addError,
      );
    };

    controller.onCancel = () async {
      await subA?.cancel();
      await subB?.cancel();
      await controller.close();
    };

    return controller.stream;
  }
}

// Helper kept local to avoid coupling StudySessionStatus/ActivityType imports.
StudyActivityType _safeActivityType(int index) {
  if (index >= 0 && index < StudyActivityType.values.length) {
    return StudyActivityType.values[index];
  }
  return StudyActivityType.other;
}
