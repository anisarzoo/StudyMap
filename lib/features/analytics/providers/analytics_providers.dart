import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../data/models/daily_study_summary.dart';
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
  return repo.watchSummariesByDateRange(null).map((summaries) {
    int totalSec = 0;
    int totalSess = 0;
    int streak = 0;

    for (final s in summaries) {
      totalSec += s.totalStudySeconds;
      totalSess += s.sessionsCompleted;
    }

    if (summaries.isNotEmpty) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      
      final summaryMap = { for (var s in summaries) s.date : s };
      
      DateTime currentCheck = today;
      if (!summaryMap.containsKey(today) && summaryMap.containsKey(yesterday)) {
         currentCheck = yesterday;
      }
      
      if (summaryMap.containsKey(currentCheck) && summaryMap[currentCheck]!.totalStudySeconds > 0) {
        while (summaryMap.containsKey(currentCheck) && summaryMap[currentCheck]!.totalStudySeconds > 0) {
          streak++;
          currentCheck = currentCheck.subtract(const Duration(days: 1));
        }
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

final analyticsProvider = StateNotifierProvider<AnalyticsNotifier, AnalyticsState>((ref) {
  return AnalyticsNotifier(
    ref.watch(dailySummaryRepositoryProvider),
    ref.watch(studySessionRepositoryProvider),
    ref.watch(selectedAnalyticsTabProvider),
  );
});

class AnalyticsNotifier extends StateNotifier<AnalyticsState> {
  final DailySummaryRepository _summaryRepo;
  final StudySessionRepository _sessionRepo;
  final String _tab;
  StreamSubscription? _summarySub;

  AnalyticsNotifier(this._summaryRepo, this._sessionRepo, this._tab) : super(const AnalyticsState()) {
    _loadData();
  }

  void _loadData() {
    _summarySub?.cancel();
    
    DateTime? startDate;
    final now = DateTime.now();
    if (_tab == '7 Days') {
      startDate = now.subtract(const Duration(days: 6));
    } else if (_tab == '30 Days') {
      startDate = now.subtract(const Duration(days: 29));
    } else if (_tab == '90 Days') {
      startDate = now.subtract(const Duration(days: 89));
    }
    
    _summarySub = _summaryRepo.watchSummariesByDateRange(startDate).listen((summaries) {
      _processSummaries(summaries);
    });

    _fetchSessions(startDate);
  }

  void _processSummaries(List<DailyStudySummary> summaries) {
    int totalSec = 0;
    int longestSec = 0;
    int totalSess = 0;

    for (final s in summaries) {
      totalSec += s.totalStudySeconds;
      totalSess += s.sessionsCompleted;
      if (s.totalStudySeconds > longestSec) longestSec = s.totalStudySeconds;
    }

    int avgSec = summaries.isNotEmpty ? totalSec ~/ summaries.length : 0;

    state = state.copyWith(
      dailySummaries: summaries,
      totalTimeSeconds: totalSec,
      longestDaySeconds: longestSec,
      averageDaySeconds: avgSec,
      totalSessions: totalSess,
    );
  }

  Future<void> _fetchSessions(DateTime? startDate) async {
    state = state.copyWith(isLoading: true);
    final sessions = await _sessionRepo.getCompletedSessionsByDateRange(startDate);
    
    final Map<String, int> bySubject = {};
    final Map<StudyActivityType, int> byActivity = {};

    for (final s in sessions) {
      if (s.endedAt == null) continue;
      final sec = s.endedAt!.difference(s.startedAt).inSeconds;
      
      bySubject[s.subjectId] = (bySubject[s.subjectId] ?? 0) + sec;
      byActivity[s.activityType] = (byActivity[s.activityType] ?? 0) + sec;
    }

    state = state.copyWith(
      isLoading: false,
      timeBySubjectId: bySubject,
      timeByActivity: byActivity,
    );
  }

  @override
  void dispose() {
    _summarySub?.cancel();
    super.dispose();
  }
}
