import 'package:flutter_test/flutter_test.dart';
import 'package:studymap/core/enums/study_activity_type.dart';
import 'package:studymap/core/enums/study_session_status.dart';
import 'package:studymap/core/utils/date_utils.dart';
import 'package:studymap/core/utils/duration_utils.dart';
import 'package:studymap/core/utils/error_utils.dart';
import 'package:studymap/data/models/study_session.dart';

void main() {
  group('date_utils', () {
    test('addCalendarDays preserves local wall-clock time across calendar boundaries', () {
      final start = DateTime(2026, 3, 7, 10, 0);
      final next = addCalendarDays(start, 3);
      expect(next, DateTime(2026, 3, 10, 10, 0));
    });

    test('calendarDaysBetween counts whole calendar days', () {
      final a = DateTime(2026, 10, 30, 23, 59);
      final b = DateTime(2026, 11, 2, 0, 1);
      expect(calendarDaysBetween(a, b), 3);
      expect(calendarDaysBetween(b, a), -3);
      expect(isSameCalendarDay(a, DateTime(2026, 10, 30, 0, 0)), isTrue);
    });
  });

  group('duration_utils', () {
    test('formats durations and clocks accurately', () {
      expect(formatStudyDuration(0), '0m');
      expect(formatStudyDuration(45, showZeroMinutes: false), '45s');
      expect(formatStudyDuration(45), '<1m');
      expect(formatStudyDuration(3720), '1h 2m');
      expect(formatTimerClock(59), '00:59');
      expect(formatTimerClock(3661), '1:01:01');
      expect(pluralize(1, 'review'), '1 review');
      expect(pluralize(3, 'review'), '3 reviews');
    });
  });

  group('StudySessionX.effectiveDurationSeconds', () {
    test('subtracts accumulated paused duration', () {
      final start = DateTime(2026, 5, 1, 10, 0, 0);
      final end = DateTime(2026, 5, 1, 10, 30, 0);
      final session = StudySession(
        id: 's1',
        subjectId: 'sub',
        sectionId: 'sec',
        topicId: 'top',
        activityType: StudyActivityType.problemSolving,
        status: StudySessionStatus.completed,
        startedAt: start,
        endedAt: end,
        totalPausedDurationSeconds: 600,
        createdAt: start,
      );
      expect(session.effectiveDurationSeconds(), 1200);
      expect(session.effectiveDurationMinutes, 20);
    });

    test('excludes ongoing pause time when currently paused', () {
      final start = DateTime(2026, 5, 1, 10, 0, 0);
      final pausedAt = DateTime(2026, 5, 1, 10, 10, 0);
      final asOf = DateTime(2026, 5, 1, 10, 25, 0);
      final session = StudySession(
        id: 's2',
        subjectId: 'sub',
        sectionId: 'sec',
        topicId: 'top',
        activityType: StudyActivityType.reading,
        status: StudySessionStatus.paused,
        startedAt: start,
        pausedAt: pausedAt,
        totalPausedDurationSeconds: 120,
        createdAt: start,
      );
      // Total 25m (1500s) - 2m prior pause (120s) - 15m current pause (900s) = 480s
      expect(session.effectiveDurationSeconds(asOf: asOf), 480);
    });
  });

  group('userFriendlyError', () {
    test('hides raw sqlite exceptions', () {
      final message = userFriendlyError(
        Exception('SqliteException: UNIQUE constraint failed: topics.id'),
      );
      expect(message.contains('SqliteException'), isFalse);
      expect(message, 'This item already exists.');
    });
  });
}

