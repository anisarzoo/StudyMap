import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/study_session.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../core/enums/study_session_status.dart';
import '../../../core/services/notification_service.dart';

class TimerState {
  final StudySession? currentSession;
  final int elapsedSeconds;

  bool get isRunning => currentSession?.status == StudySessionStatus.active;
  bool get hasSession => currentSession != null;

  TimerState({this.currentSession, this.elapsedSeconds = 0});

  TimerState copyWith({StudySession? currentSession, int? elapsedSeconds}) {
    return TimerState(
      currentSession: currentSession ?? this.currentSession,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    );
  }
}

class TimerNotifier extends StateNotifier<TimerState> {
  final StudySessionRepository _repository;
  Timer? _timer;

  TimerNotifier(this._repository) : super(TimerState()) {
    _init();
  }

  Future<void> _init() async {
    final session = await _repository.getActiveSession();
    if (session != null) {
      state = state.copyWith(currentSession: session);
      _recalculateElapsed();
      if (session.status == StudySessionStatus.active) {
        _startTicking();
      }
    }
  }

  void _recalculateElapsed() {
    final session = state.currentSession;
    if (session == null) return;

    final now = DateTime.now();
    int pausedDuration = session.totalPausedDurationSeconds;

    if (session.status == StudySessionStatus.paused && session.pausedAt != null) {
      pausedDuration += now.difference(session.pausedAt!).inSeconds;
    }

    final elapsed = now.difference(session.startedAt).inSeconds - pausedDuration;
    state = state.copyWith(elapsedSeconds: elapsed > 0 ? elapsed : 0);
  }

  void _startTicking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _recalculateElapsed();
      
      final session = state.currentSession;
      if (session != null && session.targetDurationSeconds != null) {
        final remaining = session.targetDurationSeconds! - state.elapsedSeconds;
        if (remaining <= 0) {
          stop();
        }
      }
    });
  }

  Future<void> startSession(StudySession session) async {
    _timer?.cancel();
    state = TimerState(currentSession: session, elapsedSeconds: 0);
    if (session.targetDurationSeconds != null) {
      NotificationService().scheduleTimerCompletion(
        session.targetDurationSeconds!, 
        'Focus Session Complete', 
        'Great job! You completed your focus session.',
      ).catchError((_) {});
    }
    _startTicking();
  }

  Future<void> pause() async {
    final session = state.currentSession;
    if (session == null || session.status != StudySessionStatus.active) return;

    _timer?.cancel();
    NotificationService().cancelTimerCompletion().catchError((_) {});
    
    final updated = session.copyWith(
      status: StudySessionStatus.paused,
      pausedAt: DateTime.now(),
    );
    
    await _repository.updateSession(updated);
    state = state.copyWith(currentSession: updated);
    _recalculateElapsed();
  }

  Future<void> resume() async {
    final session = state.currentSession;
    if (session == null || session.status != StudySessionStatus.paused) return;

    int extraPaused = 0;
    if (session.pausedAt != null) {
      extraPaused = DateTime.now().difference(session.pausedAt!).inSeconds;
    }

    final updated = session.copyWith(
      status: StudySessionStatus.active,
      pausedAt: null,
      totalPausedDurationSeconds: session.totalPausedDurationSeconds + extraPaused,
    );
    
    await _repository.updateSession(updated);
    state = state.copyWith(currentSession: updated);
    
    if (updated.targetDurationSeconds != null) {
      final remaining = updated.targetDurationSeconds! - state.elapsedSeconds;
      if (remaining > 0) {
        NotificationService().scheduleTimerCompletion(
          remaining, 
          'Focus Session Complete', 
          'Great job! You completed your focus session.',
        ).catchError((_) {});
      }
    }
    
    _startTicking();
  }

  Future<void> stop() async {
    final session = state.currentSession;
    if (session == null) return;
    
    _timer?.cancel();
    NotificationService().cancelTimerCompletion().catchError((_) {});
    
    // Calculate final elapsed time for the record
    _recalculateElapsed();
    
    // Complete the session
    await _repository.completeSession(session);
    
    // Clear state
    state = TimerState();
  }
  
  Future<void> cancel() async {
    final session = state.currentSession;
    if (session == null) return;
    
    _timer?.cancel();
    NotificationService().cancelTimerCompletion().catchError((_) {});
    
    final updated = session.copyWith(
      status: StudySessionStatus.cancelled,
      endedAt: DateTime.now(),
    );
    await _repository.updateSession(updated);
    
    state = TimerState();
  }

  @override
  void dispose() {
    _timer?.cancel();
    NotificationService().cancelTimerCompletion();
    super.dispose();
  }
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerState>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  return TimerNotifier(repo);
});
