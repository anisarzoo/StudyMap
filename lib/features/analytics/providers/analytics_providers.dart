import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import 'analytics_state.dart';

class LifetimeStats {
  final int totalStudySeconds;
  final int totalSessions;
  final int currentStreak;

  const LifetimeStats({
    required this.totalStudySeconds,
    required this.totalSessions,
    required this.currentStreak,
  });
}

final lifetimeStatsProvider = StreamProvider<LifetimeStats>((ref) {
  final repo = ref.watch(dailySummaryRepositoryProvider);
  final today = ref.watch(currentLocalDateProvider).valueOrNull ??
      startOfLocalDay(DateTime.now());

  return repo.watchSummariesByDateRange(null).map((summaries) {
    int totalSec = 0;
    int totalSess = 0;
    int streak = 0;

    for (final s in summaries) {
      totalSec += s.totalStudySeconds;
      totalSess += s.sessionsCompleted;
    }

    if (summaries.isNotEmpty) {
      final yesterday = addCalendarDays(today, -1);
      final summaryMap = <DateTime, DailyStudySummary>{
        for (final s in summaries) startOfLocalDay(s.date): s,
      };

      var currentCheck = today;
      if ((summaryMap[today]?.totalStudySeconds ?? 0) == 0 &&
          (summaryMap[yesterday]?.totalStudySeconds ?? 0) > 0) {
        currentCheck = yesterday;
      }

      while ((summaryMap[currentCheck]?.totalStudySeconds ?? 0) > 0) {
        streak++;
        currentCheck = addCalendarDays(currentCheck, -1);
      }
    }

    return LifetimeStats(
      totalStudySeconds: totalSec,
      totalSessions: totalSess,
      currentStreak: streak,
    );
  });
});

final selectedAnalyticsTabProvider = StateProvider<String>((ref) => '7 Days');

final analyticsProvider =
    StateNotifierProvider<AnalyticsNotifier, AnalyticsState>((ref) {
  final today = ref.watch(currentLocalDateProvider).valueOrNull ??
      startOfLocalDay(DateTime.now());
  return AnalyticsNotifier(
    ref.watch(dailySummaryRepositoryProvider),
    ref.watch(studySessionRepositoryProvider),
    ref.watch(selectedAnalyticsTabProvider),
    today,
  );
});

class AnalyticsNotifier extends StateNotifier<AnalyticsState> {
  final DailySummaryRepository _summaryRepo;
  final StudySessionRepository _sessionRepo;
  final String _tab;
  final DateTime _today;
  StreamSubscription<List<DailyStudySummary>>? _summarySub;
  StreamSubscription<List<StudySession>>? _sessionSub;

  AnalyticsNotifier(
    this._summaryRepo,
    this._sessionRepo,
    this._tab,
    this._today,
  ) : super(const AnalyticsState()) {
    _subscribe();
  }

  void _subscribe() {
    DateTime? startDate;
    int? fixedWindowDays;

    if (_tab == '7 Days') {
      fixedWindowDays = 7;
      startDate = addCalendarDays(_today, -6);
    } else if (_tab == '30 Days') {
      fixedWindowDays = 30;
      startDate = addCalendarDays(_today, -29);
    } else if (_tab == '90 Days') {
      fixedWindowDays = 90;
      startDate = addCalendarDays(_today, -89);
    }

    _summarySub = _summaryRepo.watchSummariesByDateRange(startDate).listen(
      (summaries) {
        if (!mounted) return;
        int totalSec = 0;
        int longestSec = 0;
        int totalSess = 0;

        for (final s in summaries) {
          totalSec += s.totalStudySeconds;
          totalSess += s.sessionsCompleted;
          if (s.totalStudySeconds > longestSec) {
            longestSec = s.totalStudySeconds;
          }
        }

        int windowDays;
        if (fixedWindowDays != null) {
          windowDays = fixedWindowDays;
        } else if (summaries.isNotEmpty) {
          final firstDay = startOfLocalDay(summaries.first.date);
          windowDays = calendarDaysBetween(firstDay, _today) + 1;
          if (windowDays < 1) windowDays = 1;
        } else {
          windowDays = 0;
        }

        final avgSec = windowDays > 0 ? totalSec ~/ windowDays : 0;

        state = state.copyWith(
          dailySummaries: summaries,
          totalTimeSeconds: totalSec,
          longestDaySeconds: longestSec,
          averageDaySeconds: avgSec,
          totalSessions: totalSess,
          windowDays: windowDays,
        );
      },
    );

    _sessionSub = _sessionRepo.watchCompletedSessionsByDateRange(startDate).listen(
      (sessions) {
        if (!mounted) return;
        final bySubject = <String, int>{};
        final byTopic = <String, int>{};
        final byActivity = <StudyActivityType, int>{};

        for (final s in sessions) {
          if (s.endedAt == null) continue;
          final sec = s.effectiveDurationSeconds();
          if (sec <= 0) continue;

          bySubject[s.subjectId] = (bySubject[s.subjectId] ?? 0) + sec;
          byTopic[s.topicId] = (byTopic[s.topicId] ?? 0) + sec;
          byActivity[s.activityType] = (byActivity[s.activityType] ?? 0) + sec;
        }

        state = state.copyWith(
          isLoading: false,
          timeBySubjectId: bySubject,
          timeByTopicId: byTopic,
          timeByActivity: byActivity,
        );
      },
    );
  }

  @override
  void dispose() {
    _summarySub?.cancel();
    _sessionSub?.cancel();
    super.dispose();
  }
}
