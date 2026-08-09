import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../providers/timer_provider.dart';
import '../../subjects/providers/subject_provider.dart';
import '../../flashcards/providers/topic_selection_providers.dart';
import '../../home/providers/todays_plan_provider.dart';
import '../../../shared/widgets/custom_dropdown.dart';
import '../../../app/theme/app_colors.dart';

class StartFocusDialog extends ConsumerStatefulWidget {
  final String? topicId;
  final StudyActivityType? initialActivityType;

  const StartFocusDialog({super.key, this.topicId, this.initialActivityType});

  static Future<void> show(BuildContext context, {String? topicId, StudyActivityType? initialActivityType}) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StartFocusDialog(topicId: topicId, initialActivityType: initialActivityType),
    );
  }

  @override
  ConsumerState<StartFocusDialog> createState() => _StartFocusDialogState();
}

class _StartFocusDialogState extends ConsumerState<StartFocusDialog> {
  late StudyActivityType _selectedActivity;
  int? _selectedDuration; // null means stopwatch
  
  String? _selectedSubjectId;
  String? _selectedSectionId;
  String? _selectedTopicId;

  @override
  void initState() {
    super.initState();
    _selectedActivity = widget.initialActivityType ?? StudyActivityType.reading;
    if (widget.topicId != null) {
      _selectedTopicId = widget.topicId;
    }
  }

  void _start() async {
    if (_selectedTopicId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a topic')));
      return;
    }

    final topic = await ref.read(topicRepositoryProvider).getTopic(_selectedTopicId!);
    if (topic == null) return;
    
    final section = await ref.read(sectionRepositoryProvider).getSection(topic.sectionId);
    if (section == null) return;

    final session = await ref.read(studySessionRepositoryProvider).createSession(
      subjectId: section.subjectId,
      sectionId: section.id,
      topicId: topic.id,
      activityType: _selectedActivity,
    );
    
    // Add target duration if selected
    final sessionWithTarget = session.copyWith(targetDurationSeconds: _selectedDuration);

    await ref.read(timerProvider.notifier).startSession(sessionWithTarget);
    
    // Request permission to show the timer completion notification
    await NotificationService().requestPermissions();
    
    // Automatically set the topic status to inProgress if it was notStarted
    if (topic.status == TopicStatus.notStarted) {
      final updatedTopic = topic.copyWith(status: TopicStatus.inProgress);
      await ref.read(topicRepositoryProvider).updateTopic(updatedTopic);
      ref.invalidate(todaysPlanProvider);
    }
    
    if (mounted) {
      context.pop(); // Close dialog
      context.push('/focus'); // Navigate to focus screen
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);
    final needsTopicSelection = widget.topicId == null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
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
                const Text('Start Focus Session', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
              
              if (needsTopicSelection) ...[
                const Text('What do you want to study?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 12),
                
                // Subject Dropdown
                subjectsAsync.when(
                  data: (subjects) {
                    if (subjects.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('You need to create a subject first.', style: TextStyle(color: Colors.red)),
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
                    return _buildDropdown<String>(
                      value: _selectedSubjectId,
                      hint: 'Select Subject',
                      items: subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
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
                  error: (_, stack) => const Text('Failed to load subjects'),
                ),
                const SizedBox(height: 12),

                // Section Dropdown
                if (_selectedSubjectId != null)
                  ref.watch(sectionsForSubjectProvider(_selectedSubjectId!)).when(
                    data: (sections) => _buildDropdown<String>(
                      value: _selectedSectionId,
                      hint: 'Select Section',
                      items: sections.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedSectionId = val;
                          _selectedTopicId = null;
                        });
                      },
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (_, stack) => const Text('Failed to load sections'),
                  ),
                if (_selectedSubjectId != null) const SizedBox(height: 12),

                // Topic Dropdown
                if (_selectedSectionId != null)
                  ref.watch(topicsForSectionProvider(_selectedSectionId!)).when(
                    data: (topics) => _buildDropdown<String>(
                      value: _selectedTopicId,
                      hint: 'Select Topic',
                      items: topics.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedTopicId = val;
                        });
                      },
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (_, stack) => const Text('Failed to load topics'),
                  ),
                
                const SizedBox(height: 24),
              ],

              const Text('Activity:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 12),
              _buildDropdown<StudyActivityType>(
                value: _selectedActivity,
                items: StudyActivityType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name[0].toUpperCase() + t.name.substring(1)))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedActivity = val);
                },
              ),
              
              const SizedBox(height: 24),
              const Text('Duration:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: [
                  _buildDurationChip(null, 'Stopwatch'),
                  _buildDurationChip(15 * 60, '15m'),
                  _buildDurationChip(25 * 60, '25m'),
                  _buildDurationChip(45 * 60, '45m'),
                  _buildDurationChip(60 * 60, '60m'),
                  _buildCustomDurationChip(),
                ],
              ),
              
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: (_selectedTopicId == null) ? null : _start,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        disabledForegroundColor: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.5),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Text('Start', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

  Widget _buildDropdown<T>({
    required T? value,
    String? hint,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) {
    return CustomDropdownFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      hint: hint,
    );
  }

  Widget _buildDurationChip(int? duration, String label) {
    final isSelected = _selectedDuration == duration;
    return ChoiceChip(
      label: Text(label, style: TextStyle(color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color, fontWeight: FontWeight.bold)),
      selected: isSelected,
      selectedColor: AppColors.primary,
      
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isSelected ? AppColors.primary : Theme.of(context).dividerColor.withValues(alpha: 0.5)),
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

    String label = isCustomSelected ? '${_selectedDuration! ~/ 60}m' : 'Custom';
    
    return ActionChip(
      label: Text(label, style: TextStyle(color: isCustomSelected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color, fontWeight: FontWeight.bold)),
      backgroundColor: isCustomSelected ? AppColors.primary : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isCustomSelected ? AppColors.primary : Theme.of(context).dividerColor.withValues(alpha: 0.5)),
      ),
      onPressed: () async {
        final val = await _showCustomDurationDialog();
        if (val != null) {
          setState(() {
            _selectedDuration = val * 60;
          });
        }
      },
    );
  }

  Future<int?> _showCustomDurationDialog() async {
    final controller = TextEditingController();
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Custom Duration', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter duration in minutes:', style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.8))),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 90',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              autofocus: true,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.only(left: 24, right: 24, bottom: 24, top: 8),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold))
          ),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(controller.text);
              if (val != null && val > 0) {
                Navigator.pop(context, val);
              }
            }, 
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              elevation: 0,
            ),
            child: const Text('Set', style: TextStyle(fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );
  }
}
