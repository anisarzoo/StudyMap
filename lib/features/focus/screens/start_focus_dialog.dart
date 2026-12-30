import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/custom_dropdown.dart';
import '../../flashcards/providers/topic_selection_providers.dart';
import '../../settings/providers/settings_provider.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/timer_provider.dart';

class StartFocusDialog extends ConsumerStatefulWidget {
  final String? topicId;
  final StudyActivityType? initialActivityType;
  final bool openedFromFocusScreen;
  final int? initialDurationSeconds;

  const StartFocusDialog({
    super.key,
    this.topicId,
    this.initialActivityType,
    this.openedFromFocusScreen = false,
    this.initialDurationSeconds,
  });

  static Future<void> show(
    BuildContext context, {
    String? topicId,
    StudyActivityType? initialActivityType,
    bool openedFromFocusScreen = false,
    int? initialDurationSeconds,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StartFocusDialog(
        topicId: topicId,
        initialActivityType: initialActivityType,
        openedFromFocusScreen: openedFromFocusScreen,
        initialDurationSeconds: initialDurationSeconds,
      ),
    );
  }

  @override
  ConsumerState<StartFocusDialog> createState() => _StartFocusDialogState();
}

class _StartFocusDialogState extends ConsumerState<StartFocusDialog> {
  late StudyActivityType _selectedActivity;
  int? _selectedDuration; // null means stopwatch
  late bool _pomodoroMode;
  String? _selectedSubjectId;
  String? _selectedSectionId;
  String? _selectedTopicId;
  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _selectedActivity = widget.initialActivityType ?? StudyActivityType.reading;
    _pomodoroMode = settings.pomodoroMode;
    _selectedDuration = widget.initialDurationSeconds ??
        (_pomodoroMode ? settings.pomodoroWorkMinutes * 60 : null);
    if (widget.topicId != null) {
      _selectedTopicId = widget.topicId;
    }
  }

  Future<void> _start() async {
    if (_isStarting) return;
    if (_selectedTopicId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a topic.')),
      );
      return;
    }

    final existingTimer = ref.read(timerProvider);
    if (existingTimer.hasSession) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Session already active'),
          content: const Text(
            'Starting a new focus session will cancel your current active session. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Keep Current'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Replace Session'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }

    setState(() => _isStarting = true);
    try {
      final topic =
          await ref.read(topicRepositoryProvider).getTopic(_selectedTopicId!);
      if (topic == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Selected topic was not found.')),
          );
        }
        return;
      }

      final section =
          await ref.read(sectionRepositoryProvider).getSection(topic.sectionId);
      if (section == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Selected section was not found.')),
          );
        }
        return;
      }

      final settings = ref.read(settingsProvider);
      final duration = _pomodoroMode
          ? (_selectedDuration ?? settings.pomodoroWorkMinutes * 60)
          : _selectedDuration;

      final session =
          await ref.read(studySessionRepositoryProvider).createSession(
                subjectId: section.subjectId,
                sectionId: section.id,
                topicId: topic.id,
                activityType: _selectedActivity,
                targetDurationSeconds: duration,
              );

      await ref.read(settingsProvider.notifier).recordLastFocusSetup(
            topicId: topic.id,
            activityName: _selectedActivity.name,
            durationSeconds: duration,
          );
      await ref
          .read(settingsProvider.notifier)
          .updatePomodoroSettings(enabled: _pomodoroMode);

      await ref.read(timerProvider.notifier).startSession(
            session,
            isPomodoro: _pomodoroMode,
            pomodoroRound: 1,
          );

      if (duration != null) {
        unawaited(
          NotificationService()
              .requestPermissions(requestExactAlarms: false)
              .catchError((_) {}),
        );
      }

      if (topic.status == TopicStatus.notStarted) {
        await ref
            .read(topicRepositoryProvider)
            .updateTopic(topic.copyWith(status: TopicStatus.inProgress));
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      if (!widget.openedFromFocusScreen) {
        context.push('/focus');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not start focus session. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isStarting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);
    final settings = ref.watch(settingsProvider);
    final needsTopicSelection = widget.topicId == null;
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Start Focus Session',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                if (needsTopicSelection) ...[
                  const Text(
                    'What do you want to study?',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  subjectsAsync.when(
                    data: (subjects) {
                      if (subjects.isEmpty) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'You need to create a subject first.',
                              style: TextStyle(color: AppColors.error),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                context.go('/subjects');
                              },
                              child: const Text('Go to Subjects'),
                            ),
                          ],
                        );
                      }
                      return CustomDropdownFormField<String>(
                        value: _selectedSubjectId,
                        hint: 'Select Subject',
                        items: subjects
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedSubjectId = val;
                            _selectedSectionId = null;
                            _selectedTopicId = null;
                          });
                        },
                      );
                    },
                    loading: () => const CircularProgressIndicator(),
                    error: (_, _) => const Text('Failed to load subjects.'),
                  ),
                  const SizedBox(height: 12),
                  if (_selectedSubjectId != null)
                    ref
                        .watch(sectionsForSubjectProvider(_selectedSubjectId!))
                        .when(
                          data: (sections) => CustomDropdownFormField<String>(
                            value: _selectedSectionId,
                            hint: 'Select Section',
                            emptyMessage:
                                'No sections in this subject yet. Add one first.',
                            items: sections
                                .map((s) => DropdownMenuItem(
                                      value: s.id,
                                      child: Text(s.name),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedSectionId = val;
                                _selectedTopicId = null;
                              });
                            },
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (_, _) =>
                              const Text('Failed to load sections.'),
                        ),
                  if (_selectedSubjectId != null) const SizedBox(height: 12),
                  if (_selectedSectionId != null)
                    ref
                        .watch(topicsForSectionProvider(_selectedSectionId!))
                        .when(
                          data: (topics) => CustomDropdownFormField<String>(
                            value: _selectedTopicId,
                            hint: 'Select Topic',
                            emptyMessage:
                                'No topics in this section yet. Add one first.',
                            items: topics
                                .map((t) => DropdownMenuItem(
                                      value: t.id,
                                      child: Text(t.name),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              setState(() => _selectedTopicId = val);
                            },
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (_, _) => const Text('Failed to load topics.'),
                        ),
                  const SizedBox(height: 20),
                ],
                const Text(
                  'Activity',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 10),
                CustomDropdownFormField<StudyActivityType>(
                  value: _selectedActivity,
                  items: StudyActivityType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.displayName),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedActivity = val);
                  },
                ),
                const SizedBox(height: 20),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Pomodoro Cycle',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    '${settings.pomodoroWorkMinutes}m focus • ${settings.pomodoroBreakMinutes}m break • ${settings.pomodoroLongBreakMinutes}m long break',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  value: _pomodoroMode,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() {
                      _pomodoroMode = val;
                      if (val) {
                        _selectedDuration = settings.pomodoroWorkMinutes * 60;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Duration',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: [
                    if (!_pomodoroMode) _buildDurationChip(null, 'Stopwatch'),
                    _buildDurationChip(15 * 60, '15m'),
                    _buildDurationChip(25 * 60, '25m'),
                    _buildDurationChip(45 * 60, '45m'),
                    _buildDurationChip(60 * 60, '60m'),
                    _buildCustomDurationChip(),
                  ],
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (_selectedTopicId == null || _isStarting)
                            ? null
                            : _start,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              colorScheme.surfaceContainerHighest,
                          disabledForegroundColor:
                              colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.6,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        child: _isStarting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Start',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDurationChip(int? duration, String label) {
    final isSelected = _selectedDuration == duration;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? AppColors.primary
              : Theme.of(context).dividerColor.withValues(alpha: 0.5),
        ),
      ),
      onSelected: (_) => setState(() => _selectedDuration = duration),
    );
  }

  Widget _buildCustomDurationChip() {
    final isCustomSelected = _selectedDuration != null &&
        _selectedDuration != 15 * 60 &&
        _selectedDuration != 25 * 60 &&
        _selectedDuration != 45 * 60 &&
        _selectedDuration != 60 * 60;

    final label = isCustomSelected ? '${_selectedDuration! ~/ 60}m' : 'Custom';

    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          color: isCustomSelected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: isCustomSelected ? AppColors.primary : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isCustomSelected
              ? AppColors.primary
              : Theme.of(context).dividerColor.withValues(alpha: 0.5),
        ),
      ),
      onPressed: () async {
        final val = await showDialog<int>(
          context: context,
          builder: (_) => const _CustomDurationDialog(),
        );
        if (val != null && mounted) {
          setState(() => _selectedDuration = val * 60);
        }
      },
    );
  }
}

class _CustomDurationDialog extends StatefulWidget {
  const _CustomDurationDialog();

  @override
  State<_CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<_CustomDurationDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final val = int.tryParse(_controller.text.trim());
    if (val == null || val <= 0 || val > 720) {
      setState(() => _errorText = 'Enter a whole number between 1 and 720.');
      return;
    }
    Navigator.pop(context, val);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Custom Duration',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter duration in minutes:',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            onSubmitted: (_) => _confirm(),
            decoration: InputDecoration(
              hintText: 'e.g. 90',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: 24,
        top: 8,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        ElevatedButton(
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: const Text(
            'Set',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
