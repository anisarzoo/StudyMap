import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../focus/screens/start_focus_dialog.dart';

class TopicDetailScreen extends ConsumerWidget {
  final String topicId;
  const TopicDetailScreen({super.key, required this.topicId});

  void _showActivitySelectionDialog(BuildContext context, WidgetRef ref) {
    StartFocusDialog.show(context, topicId);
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
