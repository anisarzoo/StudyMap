import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/repositories/topic_repository.dart';

class TopicNotesScreen extends ConsumerStatefulWidget {
  final String topicId;

  const TopicNotesScreen({super.key, required this.topicId});

  @override
  ConsumerState<TopicNotesScreen> createState() => _TopicNotesScreenState();
}

class _TopicNotesScreenState extends ConsumerState<TopicNotesScreen> {
  late TextEditingController _controller;
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveNotes() async {
    setState(() => _isSaving = true);
    
    final topic = await ref.read(topicFutureProvider(widget.topicId).future);
    if (topic != null) {
      final updatedTopic = topic.copyWith(notes: _controller.text);
      await ref.read(topicRepositoryProvider).updateTopic(updatedTopic);
      // Refresh the provider so other screens see the new notes
      ref.invalidate(topicFutureProvider(widget.topicId));
    }
    
    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicAsync = ref.watch(topicFutureProvider(widget.topicId));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: const Text('Topic Notes', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            )
          else
            TextButton(
              onPressed: _saveNotes,
              child: const Text('Save', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: topicAsync.when(
        data: (topic) {
          if (topic == null) {
            return const Center(child: Text('Topic not found'));
          }
          
          if (!_initialized) {
            _controller.text = topic.notes ?? '';
            _initialized = true;
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText: 'Write your notes for ${topic.name} here...',
                hintStyle: TextStyle(color: Colors.grey.shade400),
                border: InputBorder.none,
              ),
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
      ),
    );
  }
}
