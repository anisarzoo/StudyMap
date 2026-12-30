import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/study_session_status.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/study_session_repository.dart';
import 'ambient_sound_provider.dart';

const Object _sentinel = Object();

enum PomodoroPhase { none, focus, shortBreak, longBreak }

class TimerState {
  final StudySession? currentSession;
  final int elapsedSeconds;
  final StudySession? lastCompletedSession;
  final PomodoroPhase pomodoroPhase;
  final int pomodoroRound;
  final int? breakRemainingSeconds;

  bool get isRunning => currentSession?.status == StudySessionStatus.active;
  bool get isPaused => currentSession?.status == StudySessionStatus.paused;
  bool get hasSession => currentSession != null;
  bool get isOnBreak =>
      pomodoroPhase == PomodoroPhase.shortBreak ||
      pomodoroPhase == PomodoroPhase.longBreak;

  const TimerState({
    this.currentSession,
    this.elapsedSeconds = 0,
    this.lastCompletedSession,
    this.pomodoroPhase = PomodoroPhase.none,
    this.pomodoroRound = 1,
    this.breakRemainingSeconds,
  });

  TimerState copyWith({
    Object? currentSession = _sentinel,
    int? elapsedSeconds,
    Object? lastCompletedSession = _sentinel,
    PomodoroPhase? pomodoroPhase,
    int? pomodoroRound,
    Object? breakRemainingSeconds = _sentinel,
  }) {
    return TimerState(
      currentSession: currentSession == _sentinel
          ? this.currentSession
          : currentSession as StudySession?,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      lastCompletedSession: lastCompletedSession == _sentinel
          ? this.lastCompletedSession
          : lastCompletedSession as StudySession?,
      pomodoroPhase: pomodoroPhase ?? this.pomodoroPhase,
      pomodoroRound: pomodoroRound ?? this.pomodoroRound,
      breakRemainingSeconds: breakRemainingSeconds == _sentinel
          ? this.breakRemainingSeconds
          : breakRemainingSeconds as int?,
    );
  }
}

class TimerNotifier extends StateNotifier<TimerState>
    with WidgetsBindingObserver {
  final StudySessionRepository _repository;
  final Future<void> Function()? _stopAmbientSound;
  Timer? _timer;
  DateTime? _breakEndsAt;
  bool _isStopping = false;

  TimerNotifier(this._repository, [this._stopAmbientSound])
      : super(const TimerState()) {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (this.state.isOnBreak) {
        _tickBreak();
      } else if (this.state.hasSession) {
        _recalculateElapsed();
        _checkTargetReached();
      }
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
        _updateOngoingNotification(session);
      }
    }
  }

  void _updateOngoingNotification(StudySession session) {
    final hasTarget = session.targetDurationSeconds != null &&
        session.targetDurationSeconds! > 0;
    final chronometerStart = hasTarget
        ? DateTime.now().add(
            Duration(
              seconds: (session.targetDurationSeconds! - state.elapsedSeconds)
                  .clamp(0, session.targetDurationSeconds!),
            ),
          )
        : session.startedAt
            .add(Duration(seconds: session.totalPausedDurationSeconds));

    unawaited(
      NotificationService().showOngoingFocusNotification(
        title: 'Focus Session Active',
        body: session.activityType.displayName,
        chronometerStart: chronometerStart,
        countDown: hasTarget,
      ),
    );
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

  void _tickBreak() {
    final endsAt = _breakEndsAt;
    if (endsAt == null || !mounted) return;
    final rem = endsAt.difference(DateTime.now()).inSeconds;
    if (rem <= 0) {
      _timer?.cancel();
      _breakEndsAt = null;
      unawaited(NotificationService().cancelOngoingFocusNotification());
      state = state.copyWith(
        pomodoroPhase: PomodoroPhase.none,
        breakRemainingSeconds: null,
      );
    } else {
      state = state.copyWith(breakRemainingSeconds: rem);
    }
  }

  void startBreak({
    required int durationSeconds,
    required bool isLongBreak,
    required int nextRound,
  }) {
    _timer?.cancel();
    _breakEndsAt = DateTime.now().add(Duration(seconds: durationSeconds));
    state = TimerState(
      pomodoroPhase:
          isLongBreak ? PomodoroPhase.longBreak : PomodoroPhase.shortBreak,
      pomodoroRound: nextRound,
      breakRemainingSeconds: durationSeconds,
    );
    unawaited(
      NotificationService().scheduleTimerCompletion(
        durationSeconds,
        isLongBreak ? 'Long Break Complete' : 'Break Complete',
        'Ready to start your next focus session?',
      ),
    );
    unawaited(
      NotificationService().showOngoingFocusNotification(
        title: isLongBreak ? 'Long Break' : 'Short Break',
        body: 'Rest up before round $nextRound.',
        chronometerStart: _breakEndsAt!,
        countDown: true,
      ),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tickBreak());
  }

  void skipBreak() {
    _timer?.cancel();
    _breakEndsAt = null;
    unawaited(NotificationService().cancelTimerCompletion());
    unawaited(NotificationService().cancelOngoingFocusNotification());
    state = TimerState(pomodoroRound: state.pomodoroRound);
  }

  Future<void> startSession(
    StudySession session, {
    bool isPomodoro = false,
    int? pomodoroRound,
  }) async {
    _timer?.cancel();
    _breakEndsAt = null;
    _isStopping = false;
    if (!mounted) return;

    state = TimerState(
      currentSession: session,
      elapsedSeconds: 0,
      pomodoroPhase: isPomodoro ? PomodoroPhase.focus : PomodoroPhase.none,
      pomodoroRound: pomodoroRound ?? state.pomodoroRound,
    );

    if (session.targetDurationSeconds != null &&
        session.targetDurationSeconds! > 0) {
      await NotificationService().scheduleTimerCompletion(
        session.targetDurationSeconds!,
        isPomodoro ? 'Pomodoro Complete' : 'Focus Session Complete',
        'Great job! You completed your focus session.',
      );
    }
    _updateOngoingNotification(session);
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
    unawaited(NotificationService().cancelOngoingFocusNotification());

    final updated = session.copyWith(
      status: StudySessionStatus.paused,
      pausedAt: nowUtc(),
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
      final delta = nowUtc().difference(session.pausedAt!).inSeconds;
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

    _updateOngoingNotification(updated);
    _startTicking();
  }

  Future<void> changeActivity(StudyActivityType newActivity) async {
    final session = state.currentSession;
    if (session == null || _isStopping) return;
    final updated = session.copyWith(activityType: newActivity);
    await _repository.updateSession(updated);
    if (!mounted) return;
    state = state.copyWith(currentSession: updated);
    if (updated.status == StudySessionStatus.active) {
      _updateOngoingNotification(updated);
    }
  }

  /// Switches the active session's topic mid-session without losing elapsed time.
  Future<void> changeTopic({
    required String subjectId,
    required String sectionId,
    required String topicId,
  }) async {
    final session = state.currentSession;
    if (session == null || _isStopping) return;
    final updated = session.copyWith(
      subjectId: subjectId,
      sectionId: sectionId,
      topicId: topicId,
    );
    await _repository.updateSession(updated);
    if (!mounted) return;
    state = state.copyWith(currentSession: updated);
  }

  Future<StudySession?> stop({bool autoCompleted = false}) async {
    final session = state.currentSession;
    if (session == null || _isStopping) return null;

    _isStopping = true;
    _timer?.cancel();
    unawaited(NotificationService().cancelTimerCompletion());
    unawaited(NotificationService().cancelOngoingFocusNotification());
    if (_stopAmbientSound != null) {
      unawaited(_stopAmbientSound());
    }

    try {
      DateTime? endedAtOverride;
      if (autoCompleted && session.targetDurationSeconds != null) {
        final intendedEnd = session.startedAt.add(
          Duration(
            seconds: session.targetDurationSeconds! +
                session.totalPausedDurationSeconds,
          ),
        );
        final now = nowUtc();
        endedAtOverride = intendedEnd.isBefore(now) ? intendedEnd : now;
      }

      final completed = await _repository.completeSession(
        session,
        endedAtOverride: endedAtOverride,
      );

      final wasPomodoro = state.pomodoroPhase == PomodoroPhase.focus;
      final round = state.pomodoroRound;

      if (mounted) {
        state = TimerState(
          currentSession: null,
          elapsedSeconds: 0,
          lastCompletedSession: completed,
          pomodoroPhase: wasPomodoro ? PomodoroPhase.focus : PomodoroPhase.none,
          pomodoroRound: round,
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
    unawaited(NotificationService().cancelOngoingFocusNotification());
    if (_stopAmbientSound != null) {
      unawaited(_stopAmbientSound());
    }

    try {
      final now = nowUtc();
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
    super.dispose();
  }
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerState>((ref) {
  final repo = ref.watch(studySessionRepositoryProvider);
  final ambientNotifier = ref.read(ambientSoundProvider.notifier);
  return TimerNotifier(repo, ambientNotifier.stop);
});
