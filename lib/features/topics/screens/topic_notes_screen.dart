import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/topic_repository.dart';

class TopicNotesScreen extends ConsumerStatefulWidget {
  final String topicId;

  const TopicNotesScreen({super.key, required this.topicId});

  @override
  ConsumerState<TopicNotesScreen> createState() => _TopicNotesScreenState();
}

class _TopicNotesScreenState extends ConsumerState<TopicNotesScreen> {
  final _controller = TextEditingController();
  String _initialText = '';
  bool _isSaving = false;
  bool _initialized = false;

  bool get _hasUnsavedChanges => _initialized && _controller.text != _initialText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        content: const Text('You have unsaved edits to these notes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Future<void> _saveNotes() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final topic =
          await ref.read(topicRepositoryProvider).getTopic(widget.topicId);
      if (topic != null) {
        final updatedTopic = topic.copyWith(notes: _controller.text);
        await ref.read(topicRepositoryProvider).updateTopic(updatedTopic);
        _initialText = _controller.text;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notes saved.')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not save notes. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicAsync = ref.watch(topicFutureProvider(widget.topicId));

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscard();
        if (discard && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (_hasUnsavedChanges) {
                final discard = await _confirmDiscard();
                if (discard && context.mounted) {
                  context.pop();
                }
              } else {
                context.pop();
              }
            },
          ),
          title: const Text(
            'Topic Notes',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            if (_isSaving)
              const Padding(
                padding: EdgeInsets.only(right: 16.0),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              TextButton(
                onPressed: _saveNotes,
                child: const Text(
                  'Save',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        body: topicAsync.when(
          data: (topic) {
            if (topic == null) {
              return const Center(child: Text('Topic not found.'));
            }

            if (!_initialized) {
              _initialText = topic.notes ?? '';
              _controller.text = _initialText;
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
                  hintStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Text('Could not load notes. Please try again.'),
          ),
        ),
      ),
    );
  }
}
