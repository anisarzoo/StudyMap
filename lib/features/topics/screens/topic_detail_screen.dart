import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../focus/providers/timer_provider.dart';

class TopicDetailScreen extends ConsumerWidget {
  final String topicId;
  const TopicDetailScreen({super.key, required this.topicId});

  void _startFocusSession(BuildContext context, WidgetRef ref, StudyActivityType type) async {
    final topic = await ref.read(topicRepositoryProvider).getTopic(topicId);
    if (topic == null) return;
    
    final section = await ref.read(sectionRepositoryProvider).getSection(topic.sectionId);
    if (section == null) return;

    final session = await ref.read(studySessionRepositoryProvider).createSession(
      subjectId: section.subjectId,
      sectionId: section.id,
      topicId: topic.id,
      activityType: type,
    );

    await ref.read(timerProvider.notifier).startSession(session);
    
    if (context.mounted) {
      context.go('/focus');
    }
  }

  void _showActivitySelectionDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Select Activity',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              ...StudyActivityType.values.map((type) => ListTile(
                    title: Text(type.name.toUpperCase()),
                    onTap: () {
                      Navigator.pop(context);
                      _startFocusSession(context, ref, type);
                    },
                  )),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Topic Details'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Details for Topic ID: $topicId'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _showActivitySelectionDialog(context, ref),
              child: const Text('Start Focus Session'),
            ),
          ],
        ),
      ),
    );
  }
}
