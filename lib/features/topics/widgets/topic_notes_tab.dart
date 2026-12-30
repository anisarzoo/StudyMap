import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../data/repositories/topic_repository.dart';
import 'markdown_notes_view.dart';

class TopicNotesTab extends ConsumerStatefulWidget {
  final domain.Topic topic;
  const TopicNotesTab({super.key, required this.topic});

  @override
  ConsumerState<TopicNotesTab> createState() => _TopicNotesTabState();
}

class _TopicNotesTabState extends ConsumerState<TopicNotesTab> {
  bool _showPreview = true;

  Future<void> _toggleChecklist(int lineIndex, bool checked) async {
    final current = widget.topic.notes ?? '';
    final updated = MarkdownNotesView.toggleChecklistLine(
      current,
      lineIndex,
      checked,
    );
    if (updated == current) return;

    try {
      await ref
          .read(topicRepositoryProvider)
          .updateTopic(widget.topic.copyWith(notes: updated));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not update checklist item. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final notes = widget.topic.notes;
    final hasNotes = notes != null && notes.trim().isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'My Notes',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasNotes)
                    IconButton(
                      tooltip: _showPreview ? 'View Raw' : 'View Preview',
                      icon: Icon(
                        _showPreview
                            ? Icons.code_rounded
                            : Icons.visibility_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () =>
                          setState(() => _showPreview = !_showPreview),
                    ),
                  TextButton.icon(
                    onPressed: () =>
                        context.push('/topic-notes/${widget.topic.id}'),
                    icon: const Icon(
                      Icons.edit,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Edit',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!hasNotes)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color:
                    colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.edit_document,
                    size: 48,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No notes yet.',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () =>
                        context.push('/topic-notes/${widget.topic.id}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Start Writing'),
                  ),
                ],
              ),
            )
          else if (_showPreview)
            MarkdownNotesView(
              markdown: notes,
              onToggleChecklist: _toggleChecklist,
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color:
                    colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                notes,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  fontFamily: 'monospace',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
