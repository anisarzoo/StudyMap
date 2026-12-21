import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/study_session_status.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/study_session_repository.dart';
import 'ambient_sound_provider.dart';

const Object _sentinel = Object();

class TimerState {
  final StudySession? currentSession;
  final int elapsedSeconds;
  final StudySession? lastCompletedSession;

  bool get isRunning => currentSession?.status == StudySessionStatus.active;
  bool get isPaused => currentSession?.status == StudySessionStatus.paused;
  bool get hasSession => currentSession != null;

  const TimerState({
    this.currentSession,
    this.elapsedSeconds = 0,
    this.lastCompletedSession,
  });

  TimerState copyWith({
    Object? currentSession = _sentinel,
    int? elapsedSeconds,
    Object? lastCompletedSession = _sentinel,
  }) {
    return TimerState(
      currentSession: currentSession == _sentinel
          ? this.currentSession
          : currentSession as StudySession?,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      lastCompletedSession: lastCompletedSession == _sentinel
          ? this.lastCompletedSession
          : lastCompletedSession as StudySession?,
    );
  }
}

class TimerNotifier extends StateNotifier<TimerState>
    with WidgetsBindingObserver {
  final StudySessionRepository _repository;
  final Future<void> Function()? _stopAmbientSound;
  Timer? _timer;
  bool _isStopping = false;

  TimerNotifier(this._repository, [this._stopAmbientSound])
      : super(const TimerState()) {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && this.state.hasSession) {
      _recalculateElapsed();
      _checkTargetReached();
    }
  }

  Future<void> _init() async {
    final session = await _repository.getActiveSession();
    if (!mounted || session == null) return;
    state = state.copyWith(currentSession: session);
    _recalculateElapsed();
    if (session.status == StudySessionStatus.active) {
      final reached = _checkTargetReached();
      if (!reached) {
        _startTicking();
      }
    }
  }

  void _recalculateElapsed() {
    final session = state.currentSession;
    if (session == null || !mounted) return;
    state = state.copyWith(elapsedSeconds: session.effectiveDurationSeconds());
  }

  bool _checkTargetReached() {
    final session = state.currentSession;
    if (session == null || session.targetDurationSeconds == null) return false;
    final remaining = session.targetDurationSeconds! - state.elapsedSeconds;
    if (remaining <= 0) {
      stop(autoCompleted: true);
      return true;
    }
    return false;
  }

  void _startTicking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _recalculateElapsed();
      _checkTargetReached();
    });
  }

  Future<void> startSession(StudySession session) async {
    _timer?.cancel();
    _isStopping = false;
    if (!mounted) return;

    state = TimerState(currentSession: session, elapsedSeconds: 0);
    if (session.targetDurationSeconds != null &&
        session.targetDurationSeconds! > 0) {
      await NotificationService().scheduleTimerCompletion(
        session.targetDurationSeconds!,
        'Focus Session Complete',
        'Great job! You completed your focus session.',
      );
    }
    if (mounted) {
      _startTicking();
    }
  }

  Future<void> pause() async {
    final session = state.currentSession;
    if (session == null ||
        session.status != StudySessionStatus.active ||
        _isStopping) {
      return;
    }

    _timer?.cancel();
    unawaited(NotificationService().cancelTimerCompletion());

    final updated = session.copyWith(
      status: StudySessionStatus.paused,
      pausedAt: DateTime.now(),
    );

    await _repository.updateSession(updated);
    if (!mounted) return;
    state = state.copyWith(currentSession: updated);
    _recalculateElapsed();
  }

  Future<void> resume() async {
    final session = state.currentSession;
    if (session == null ||
        session.status != StudySessionStatus.paused ||
        _isStopping) {
      return;
    }

    int extraPaused = 0;
    if (session.pausedAt != null) {
      final delta = DateTime.now().difference(session.pausedAt!).inSeconds;
      if (delta > 0) extraPaused = delta;
    }

    final updated = session.copyWith(
      status: StudySessionStatus.active,
      pausedAt: null,
      totalPausedDurationSeconds:
          session.totalPausedDurationSeconds + extraPaused,
    );

    await _repository.updateSession(updated);
    if (!mounted) return;
    state = state.copyWith(currentSession: updated);
    _recalculateElapsed();

    if (updated.targetDurationSeconds != null) {
      final remaining = updated.targetDurationSeconds! - state.elapsedSeconds;
      if (remaining > 0) {
        unawaited(NotificationService().scheduleTimerCompletion(
          remaining,
          'Focus Session Complete',
          'Great job! You completed your focus session.',
        ));
      } else {
        await stop(autoCompleted: true);
        return;
      }
    }

    _startTicking();
  }

  Future<void> changeActivity(StudyActivityType newActivity) async {
    final session = state.currentSession;
    if (session == null || _isStopping) return;
    final updated = session.copyWith(activityType: newActivity);
    await _repository.updateSession(updated);
    if (!mounted) return;
    state = state.copyWith(currentSession: updated);
  }

  /// Completes the current session safely (idempotent via `_isStopping`).
  /// Returns the completed session record, or `null` if none was active.
  Future<StudySession?> stop({bool autoCompleted = false}) async {
    final session = state.currentSession;
    if (session == null || _isStopping) return null;

    _isStopping = true;
    _timer?.cancel();
    unawaited(NotificationService().cancelTimerCompletion());
    if (_stopAmbientSound != null) {
      unawaited(_stopAmbientSound());
    }

    try {
      DateTime? endedAtOverride;
      if (autoCompleted && session.targetDurationSeconds != null) {
        // Clamp auto-completed sessions cleanly to the intended target end.
        final intendedEnd = session.startedAt.add(
          Duration(
            seconds: session.targetDurationSeconds! +
                session.totalPausedDurationSeconds,
          ),
        );
        final now = DateTime.now();
        endedAtOverride = intendedEnd.isBefore(now) ? intendedEnd : now;
      }

      final completed = await _repository.completeSession(
        session,
        endedAtOverride: endedAtOverride,
      );

      if (mounted) {
        state = TimerState(
          currentSession: null,
          elapsedSeconds: 0,
          lastCompletedSession: completed,
        );
      }
      return completed;
    } finally {
      _isStopping = false;
    }
  }

  void clearLastCompleted() {
    if (state.lastCompletedSession != null) {
      state = state.copyWith(lastCompletedSession: null);
    }
  }

  Future<void> cancel() async {
    final session = state.currentSession;
    if (session == null || _isStopping) return;

    _isStopping = true;
    _timer?.cancel();
    unawaited(NotificationService().cancelTimerCompletion());
    if (_stopAmbientSound != null) {
      unawaited(_stopAmbientSound());
    }

    try {
      final now = DateTime.now();
      var totalPaused = session.totalPausedDurationSeconds;
      if (session.status == StudySessionStatus.paused &&
          session.pausedAt != null) {
        final extra = now.difference(session.pausedAt!).inSeconds;
        if (extra > 0) totalPaused += extra;
      }
      final updated = session.copyWith(
        status: StudySessionStatus.cancelled,
        pausedAt: null,
        endedAt: now,
        totalPausedDurationSeconds: totalPaused,
      );
      await _repository.updateSession(updated);
      if (mounted) {
        state = const TimerState();
      }
    } finally {
      _isStopping = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    // Do NOT cancel the scheduled completion notification here; an active
    // session's notification must remain scheduled if the provider is rebuilt.
    super.dispose();
  }
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerState>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  final ambientNotifier = ref.read(ambientSoundProvider.notifier);
  return TimerNotifier(
    repo,
    ambientNotifier.stop,
  );
});
