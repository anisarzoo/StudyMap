import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../providers/timer_provider.dart';

class StartFocusDialog extends ConsumerStatefulWidget {
  final String topicId;
  final StudyActivityType? initialActivityType;

  const StartFocusDialog({super.key, required this.topicId, this.initialActivityType});

  static Future<void> show(BuildContext context, String topicId, {StudyActivityType? initialActivityType}) {
    return showDialog(
      context: context,
      builder: (context) => StartFocusDialog(topicId: topicId, initialActivityType: initialActivityType),
    );
  }

  @override
  ConsumerState<StartFocusDialog> createState() => _StartFocusDialogState();
}

class _StartFocusDialogState extends ConsumerState<StartFocusDialog> {
  late StudyActivityType _selectedActivity;
  int? _selectedDuration; // null means stopwatch

  @override
  void initState() {
    super.initState();
    _selectedActivity = widget.initialActivityType ?? StudyActivityType.reading;
  }

  void _start() async {
    final topic = await ref.read(topicRepositoryProvider).getTopic(widget.topicId);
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
    
    if (mounted) {
      context.pop();
      context.go('/focus');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Start Focus Session'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Activity:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<StudyActivityType>(
            initialValue: _selectedActivity,
            decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12)),
            items: StudyActivityType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase()))).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedActivity = val);
            },
          ),
          const SizedBox(height: 16),
          const Text('Duration:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8.0,
            children: [
              _buildDurationChip(null, 'Stopwatch'),
              _buildDurationChip(15 * 60, '15m'),
              _buildDurationChip(25 * 60, '25m'),
              _buildDurationChip(45 * 60, '45m'),
              _buildDurationChip(60 * 60, '60m'),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _start, child: const Text('Start')),
      ],
    );
  }

  Widget _buildDurationChip(int? duration, String label) {
    final isSelected = _selectedDuration == duration;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedDuration = duration),
    );
  }
}
