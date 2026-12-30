import 'package:flutter/material.dart';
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
          'Are you sure you want to leave? Your timer will keep running in the background.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Continue Session'),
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
        title: const Text('Cancel session?'),
        content: const Text(
          'This session will not be counted in your study statistics.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Keep Studying'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard Session'),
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                      const Text(
                        'Switch Topic',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your elapsed timer stays intact.',
                        style: TextStyle(
                          fontSize: 12,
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
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 12),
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
                        child: ElevatedButton(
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
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Change Activity',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ...StudyActivityType.values.map(
              (type) => ListTile(
                title: Text(type.displayName),
                trailing: type == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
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
    final colorScheme = Theme.of(context).colorScheme;
    final isLongBreak = round % 4 == 0;
    final breakMinutes = isLongBreak
        ? settings.pomodoroLongBreakMinutes
        : settings.pomodoroBreakMinutes;

    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.celebration_rounded,
                  size: 38,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                wasPomodoro ? 'Round $round Complete!' : 'Session Complete!',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                wasPomodoro
                    ? (isLongBreak
                        ? 'Awesome streak — take a ${breakMinutes}m long break.'
                        : 'Take a ${breakMinutes}m break before round ${round + 1}.')
                    : 'Great work staying focused.',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(sheetCtx).dividerColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    if (subject != null)
                      Text(
                        subject.name.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      topic?.name ?? 'Study Topic',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            completed.activityType.displayName,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '•',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeDisplay,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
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
                child: ElevatedButton(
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    wasPomodoro ? 'Start ${breakMinutes}m Break' : 'Done',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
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
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Study Again',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  if (topic != null && subject != null) ...[
                    const SizedBox(width: 12),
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
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'View Topic',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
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
        backgroundColor: AppColors.success.withValues(alpha: 0.92),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => _leaveScreen(context),
          ),
          title: Text(
            isLong ? 'Long Break' : 'Short Break',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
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
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Next up: Round ${timerState.pomodoroRound}',
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () {
                    timerNotifier.skipBreak();
                    StartFocusDialog.show(context, openedFromFocusScreen: true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.success,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Skip Break & Start Focus',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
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
        backgroundColor: AppColors.primary,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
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
                ? 'Pomodoro • Round ${timerState.pomodoroRound}'
                : 'Focus Session',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.music_note, color: Colors.white),
              tooltip: 'Focus sounds',
              onPressed: () => _showAmbientSoundPicker(context),
            ),
            if (isSessionActive)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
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
                        Icon(Icons.menu_book_outlined, size: 20),
                        SizedBox(width: 12),
                        Text('Change Topic'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'activity',
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz_rounded, size: 20),
                        SizedBox(width: 12),
                        Text('Change Activity'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'cancel',
                    child: Row(
                      children: [
                        Icon(Icons.close_rounded, color: AppColors.error, size: 20),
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
              const SizedBox(height: 24),
              if (timerState.hasSession)
                _buildTopicHeader(timerState)
              else
                const Text(
                  'No Active Session',
                  style: TextStyle(color: Colors.white, fontSize: 24),
                ),
              const Spacer(),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    height: 260,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 14,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.amber.shade400,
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
                          fontSize: 56,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        timerState.isPaused
                            ? 'Paused'
                            : (hasTarget ? 'Time Remaining' : 'Elapsed Time'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 52),
              if (timerState.hasSession)
                ElevatedButton.icon(
                  onPressed: () {
                    if (timerState.isRunning) {
                      timerNotifier.pause();
                    } else {
                      timerNotifier.resume();
                    }
                  },
                  icon: Icon(
                    timerState.isRunning ? Icons.pause : Icons.play_arrow,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  label: Text(
                    timerState.isRunning ? 'Pause' : 'Resume',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                )
              else
                ElevatedButton(
                  onPressed: () {
                    StartFocusDialog.show(
                      context,
                      openedFromFocusScreen: true,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Choose a Topic to Study',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48.0),
                child: Consumer(
                  builder: (context, ref, child) {
                    final todaySummaryAsync = ref.watch(todaySummaryProvider);
                    return todaySummaryAsync.when(
                      data: (summary) {
                        final sessions = summary?.sessionsCompleted ?? 0;
                        final totalSec = summary?.totalStudySeconds ?? 0;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              children: [
                                const Text(
                                  'Sessions',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$sessions',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                const Text(
                                  'Today',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatStudyDuration(totalSec),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                      loading: () => const SizedBox(height: 40),
                      error: (_, _) => const SizedBox(height: 40),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              const Divider(color: Colors.white24, height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _BottomAction(
                          icon: Icons.check_box_outlined,
                          label: 'Finish',
                          enabled: isSessionActive,
                          onTap: isSessionActive
                              ? () => ref.read(timerProvider.notifier).stop()
                              : null,
                        ),
                        _BottomAction(
                          icon: Icons.edit_document,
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
                      ],
                    ),
                    const SizedBox(height: 8),
                    IconButton(
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.white70,
                      ),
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
      return const Text('Loading topic...', style: TextStyle(color: Colors.white70));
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
              '${subject.name} • ${section.name}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 8),
          Text(
            topic.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => _showActivityPicker(context, session.activityType),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    session.activityType.displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.expand_more_rounded,
                    color: Colors.white70,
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Consumer(
          builder: (sheetCtx, ref, _) {
            final state = ref.watch(ambientSoundProvider);
            final notifier = ref.read(ambientSoundProvider.notifier);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Focus Sounds',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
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
                                  : Icons.music_note_rounded,
                              color: isSelected
                                  ? AppColors.primary
                                  : Theme.of(sheetCtx)
                                      .colorScheme
                                      .onSurfaceVariant,
                            ),
                            title: Text(
                              sound.name,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected ? AppColors.primary : null,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: AppColors.primary,
                                  )
                                : null,
                            onTap: () => notifier.selectSound(sound),
                          );
                        },
                      ),
                    ),
                    if (state.selectedSound.id != 'none') ...[
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Row(
                          children: [
                            const Icon(Icons.volume_down_rounded),
                            Expanded(
                              child: Slider(
                                value: state.volume,
                                onChanged: notifier.setVolume,
                                activeColor: AppColors.primary,
                              ),
                            ),
                            const Icon(Icons.volume_up_rounded),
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
      opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        splashColor: Colors.white24,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
