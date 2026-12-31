import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../../shared/widgets/custom_dropdown.dart';
import '../../flashcards/providers/topic_selection_providers.dart';
import '../../settings/providers/settings_provider.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/ambient_sound_provider.dart';
import '../providers/timer_provider.dart';
import 'start_focus_dialog.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  bool _sheetOpen = false;

  void _leaveScreen(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<bool> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Focus session is running'),
        content: const Text(
          'Your timer will keep running in the background if you leave.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  Future<void> _confirmCancelSession(BuildContext context) async {
    final cancel = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard session?'),
        content: const Text(
          'This session will not be added to your study statistics.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Keep Studying'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (cancel == true) {
      await ref.read(timerProvider.notifier).cancel();
    }
  }

  Future<void> _showChangeTopicSheet(BuildContext context) async {
    String? subjectId;
    String? sectionId;
    String? topicId;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Consumer(
                builder: (_, ref, _) {
                  final subjects = ref.watch(subjectsProvider).valueOrNull ?? [];
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Switch Topic',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your elapsed time stays intact.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      CustomDropdownFormField<String>(
                        value: subjectId,
                        hint: 'Select Subject',
                        items: subjects
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name),
                                ))
                            .toList(),
                        onChanged: (val) => setSheetState(() {
                          subjectId = val;
                          sectionId = null;
                          topicId = null;
                        }),
                      ),
                      if (subjectId != null) ...[
                        const SizedBox(height: 10),
                        CustomDropdownFormField<String>(
                          value: sectionId,
                          hint: 'Select Section',
                          items: (ref
                                      .watch(
                                          sectionsForSubjectProvider(subjectId!))
                                      .valueOrNull ??
                                  [])
                              .map((s) => DropdownMenuItem(
                                    value: s.id,
                                    child: Text(s.name),
                                  ))
                              .toList(),
                          onChanged: (val) => setSheetState(() {
                            sectionId = val;
                            topicId = null;
                          }),
                        ),
                      ],
                      if (sectionId != null) ...[
                        const SizedBox(height: 10),
                        CustomDropdownFormField<String>(
                          value: topicId,
                          hint: 'Select Topic',
                          items: (ref
                                      .watch(topicsForSectionProvider(sectionId!))
                                      .valueOrNull ??
                                  [])
                              .map((t) => DropdownMenuItem(
                                    value: t.id,
                                    child: Text(t.name),
                                  ))
                              .toList(),
                          onChanged: (val) => setSheetState(() => topicId = val),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: (subjectId != null &&
                                  sectionId != null &&
                                  topicId != null)
                              ? () async {
                                  await ref
                                      .read(timerProvider.notifier)
                                      .changeTopic(
                                        subjectId: subjectId!,
                                        sectionId: sectionId!,
                                        topicId: topicId!,
                                      );
                                  if (sheetCtx.mounted) {
                                    Navigator.pop(sheetCtx);
                                  }
                                }
                              : null,
                          child: const Text('Switch Topic'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showActivityPicker(
    BuildContext context,
    StudyActivityType current,
  ) async {
    final picked = await showModalBottomSheet<StudyActivityType>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                'Change Activity',
                style: Theme.of(sheetCtx).textTheme.titleLarge,
              ),
            ),
            ...StudyActivityType.values.map(
              (type) => ListTile(
                title: Text(type.displayName),
                trailing: type == current
                    ? Icon(
                        Icons.check_rounded,
                        color: Theme.of(sheetCtx).colorScheme.primary,
                      )
                    : null,
                onTap: () => Navigator.pop(sheetCtx, type),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && picked != current) {
      await ref.read(timerProvider.notifier).changeActivity(picked);
    }
  }

  Future<void> _showCompletionSheet(StudySession completed) async {
    if (_sheetOpen || !mounted) return;
    _sheetOpen = true;
    final timerState = ref.read(timerProvider);
    final wasPomodoro = timerState.pomodoroPhase == PomodoroPhase.focus;
    final round = timerState.pomodoroRound;
    final settings = ref.read(settingsProvider);
    ref.read(timerProvider.notifier).clearLastCompleted();

    final topic =
        await ref.read(topicRepositoryProvider).getTopic(completed.topicId);
    final section = topic != null
        ? await ref.read(sectionRepositoryProvider).getSection(topic.sectionId)
        : null;
    final subject = section != null
        ? await ref.read(subjectRepositoryProvider).getSubject(section.subjectId)
        : null;

    if (!mounted) {
      _sheetOpen = false;
      return;
    }

    final durationSeconds = completed.effectiveDurationSeconds();
    final timeDisplay = formatStudyDuration(
      durationSeconds,
      showZeroMinutes: false,
    );
    final scheme = Theme.of(context).colorScheme;
    final isLongBreak = round % 4 == 0;
    final breakMinutes = isLongBreak
        ? settings.pomodoroLongBreakMinutes
        : settings.pomodoroBreakMinutes;

    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 28,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                wasPomodoro ? 'Round $round complete' : 'Session complete',
                style: Theme.of(sheetCtx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                wasPomodoro
                    ? (isLongBreak
                        ? 'Take a ${breakMinutes}m long break.'
                        : 'Take a ${breakMinutes}m break before round ${round + 1}.')
                    : 'Saved to your study history.',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              AppCard(
                color: scheme.surfaceContainerLow,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (subject != null)
                      Text(
                        subject.name.toUpperCase(),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      topic?.name ?? 'Study Topic',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppStatusPill(
                          label: completed.activityType.displayName,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          timeDisplay,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    if (wasPomodoro) {
                      ref.read(timerProvider.notifier).startBreak(
                            durationSeconds: breakMinutes * 60,
                            isLongBreak: isLongBreak,
                            nextRound: isLongBreak ? 1 : round + 1,
                          );
                    } else if (mounted) {
                      context.go('/home');
                    }
                  },
                  child: Text(wasPomodoro ? 'Start ${breakMinutes}m Break' : 'Done'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        if (mounted) {
                          StartFocusDialog.show(
                            context,
                            topicId: completed.topicId,
                            initialActivityType: completed.activityType,
                            openedFromFocusScreen: true,
                          );
                        }
                      },
                      child: const Text('Study Again'),
                    ),
                  ),
                  if (topic != null && subject != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          if (mounted) {
                            context.go(
                              '/subjects/${subject.id}/topics/${topic.id}',
                            );
                          }
                        },
                        child: const Text('View Topic'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
    _sheetOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TimerState>(timerProvider, (previous, next) {
      final completed = next.lastCompletedSession;
      if (completed != null && previous?.lastCompletedSession != completed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showCompletionSheet(completed);
        });
      }
    });

    final timerState = ref.watch(timerProvider);
    final timerNotifier = ref.read(timerProvider.notifier);

    if (timerState.isOnBreak) {
      final rem = timerState.breakRemainingSeconds ?? 0;
      final isLong = timerState.pomodoroPhase == PomodoroPhase.longBreak;
      return Scaffold(
        backgroundColor: const Color(0xFF13241C),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            onPressed: () => _leaveScreen(context),
          ),
          title: Text(
            isLong ? 'Long Break' : 'Short Break',
            style: const TextStyle(color: Colors.white, fontSize: 17),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  formatTimerClock(rem),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 64,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Next up: Round ${timerState.pomodoroRound}',
                  style: const TextStyle(color: Colors.white60, fontSize: 15),
                ),
                const SizedBox(height: 36),
                OutlinedButton(
                  onPressed: () {
                    timerNotifier.skipBreak();
                    StartFocusDialog.show(context, openedFromFocusScreen: true);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white30),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                  ),
                  child: const Text('Skip Break'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    int displaySeconds = timerState.elapsedSeconds;
    double progress = 0.0;
    final hasTarget = timerState.hasSession &&
        timerState.currentSession!.targetDurationSeconds != null &&
        timerState.currentSession!.targetDurationSeconds! > 0;

    if (hasTarget) {
      final target = timerState.currentSession!.targetDurationSeconds!;
      displaySeconds = (target - timerState.elapsedSeconds).clamp(0, target);
      progress = (timerState.elapsedSeconds / target).clamp(0.0, 1.0);
    } else if (timerState.hasSession) {
      progress = (timerState.elapsedSeconds % 60) / 60.0;
    }

    final isSessionActive = timerState.hasSession;

    return PopScope(
      canPop: !isSessionActive,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await _confirmLeave(context);
        if (leave && context.mounted) {
          _leaveScreen(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.focusCanvas,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          iconTheme: const IconThemeData(color: Colors.white70),
          leading: IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 26),
            tooltip: 'Leave focus screen',
            onPressed: () async {
              if (isSessionActive) {
                final leave = await _confirmLeave(context);
                if (leave && context.mounted) _leaveScreen(context);
              } else {
                _leaveScreen(context);
              }
            },
          ),
          title: Text(
            timerState.pomodoroPhase == PomodoroPhase.focus
                ? 'Pomodoro · Round ${timerState.pomodoroRound}'
                : 'Focus',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.graphic_eq_rounded, size: 21),
              tooltip: 'Focus sounds',
              onPressed: () => _showAmbientSoundPicker(context),
            ),
            if (isSessionActive)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (value) {
                  if (value == 'topic') {
                    _showChangeTopicSheet(context);
                  } else if (value == 'activity') {
                    _showActivityPicker(
                      context,
                      timerState.currentSession!.activityType,
                    );
                  } else if (value == 'cancel') {
                    _confirmCancelSession(context);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'topic',
                    child: Row(
                      children: [
                        Icon(Icons.menu_book_outlined, size: 19),
                        SizedBox(width: 12),
                        Text('Change Topic'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'activity',
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz_rounded, size: 19),
                        SizedBox(width: 12),
                        Text('Change Activity'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'cancel',
                    child: Row(
                      children: [
                        Icon(Icons.close_rounded,
                            color: AppColors.error, size: 19),
                        SizedBox(width: 12),
                        Text(
                          'Discard Session',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              if (timerState.hasSession)
                _buildTopicHeader(timerState)
              else
                const Text(
                  'Ready to focus',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const Spacer(),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 248,
                    height: 248,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 7,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        timerState.isPaused
                            ? Colors.white38
                            : AppColors.focusAccent,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatTimerClock(displaySeconds),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 54,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        timerState.isPaused
                            ? 'Paused'
                            : (hasTarget ? 'remaining' : 'elapsed'),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 13.5,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 44),
              if (timerState.hasSession)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        if (timerState.isRunning) {
                          timerNotifier.pause();
                        } else {
                          timerNotifier.resume();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.focusCanvas,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 14,
                        ),
                      ),
                      icon: Icon(
                        timerState.isRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 20,
                      ),
                      label: Text(timerState.isRunning ? 'Pause' : 'Resume'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => ref.read(timerProvider.notifier).stop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 19),
                      label: const Text('Finish'),
                    ),
                  ],
                )
              else
                FilledButton(
                  onPressed: () {
                    StartFocusDialog.show(
                      context,
                      openedFromFocusScreen: true,
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.focusCanvas,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                  ),
                  child: const Text('Choose a Topic'),
                ),
              const Spacer(),
              Consumer(
                builder: (context, ref, _) {
                  final summary = ref.watch(todaySummaryProvider).valueOrNull;
                  final sessions = summary?.sessionsCompleted ?? 0;
                  final totalSec = summary?.totalStudySeconds ?? 0;
                  return Text(
                    '$sessions ${sessions == 1 ? 'session' : 'sessions'} today  ·  ${formatStudyDuration(totalSec)}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _BottomAction(
                      icon: Icons.edit_note_rounded,
                      label: 'Notes',
                      enabled: isSessionActive,
                      onTap: isSessionActive
                          ? () => context.push(
                                '/topic-notes/${timerState.currentSession!.topicId}',
                              )
                          : null,
                    ),
                    _BottomAction(
                      icon: Icons.style_outlined,
                      label: 'Flashcards',
                      enabled: true,
                      onTap: () => context.push('/flashcards'),
                    ),
                    _BottomAction(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Switch Topic',
                      enabled: isSessionActive,
                      onTap: isSessionActive
                          ? () => _showChangeTopicSheet(context)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopicHeader(TimerState timerState) {
    final session = timerState.currentSession!;
    final topic = ref.watch(topicFutureProvider(session.topicId)).valueOrNull;
    if (topic == null) {
      return const Text(
        'Loading topic...',
        style: TextStyle(color: Colors.white60),
      );
    }
    final section =
        ref.watch(sectionFutureProvider(topic.sectionId)).valueOrNull;
    final subject = section != null
        ? ref.watch(subjectFutureProvider(section.subjectId)).valueOrNull
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          if (subject != null && section != null)
            Text(
              '${subject.name} · ${section.name}',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 6),
          Text(
            topic.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => _showActivityPicker(context, session.activityType),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    session.activityType.displayName,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.expand_more_rounded,
                    color: Colors.white54,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAmbientSoundPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return Consumer(
          builder: (sheetCtx, ref, _) {
            final state = ref.watch(ambientSoundProvider);
            final notifier = ref.read(ambientSoundProvider.notifier);
            final scheme = Theme.of(sheetCtx).colorScheme;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Focus Sounds',
                      style: Theme.of(sheetCtx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: availableAmbientSounds.length,
                        itemBuilder: (context, index) {
                          final sound = availableAmbientSounds[index];
                          final isSelected =
                              state.selectedSound.id == sound.id;
                          return ListTile(
                            leading: Icon(
                              sound.id == 'none'
                                  ? Icons.volume_off_rounded
                                  : Icons.graphic_eq_rounded,
                              color: isSelected
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            title: Text(
                              sound.name,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected ? scheme.primary : null,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(
                                    Icons.check_rounded,
                                    color: scheme.primary,
                                  )
                                : null,
                            onTap: () => notifier.selectSound(sound),
                          );
                        },
                      ),
                    ),
                    if (state.selectedSound.id != 'none') ...[
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            const Icon(Icons.volume_down_rounded, size: 20),
                            Expanded(
                              child: Slider(
                                value: state.volume,
                                onChanged: notifier.setVolume,
                                activeColor: scheme.primary,
                              ),
                            ),
                            const Icon(Icons.volume_up_rounded, size: 20),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BottomAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  const _BottomAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.35,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white70, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
