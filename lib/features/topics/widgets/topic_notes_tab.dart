import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/topic.dart' as domain;
import '../../../data/repositories/topic_repository.dart';
import '../../../core/utils/error_utils.dart';
import '../../../shared/widgets/app_ui.dart';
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
    final scheme = Theme.of(context).colorScheme;
    final notes = widget.topic.notes;
    final hasNotes = notes != null && notes.trim().isNotEmpty;

    if (!hasNotes) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: AppEmptyState(
          icon: Icons.edit_note_rounded,
          title: 'No notes yet',
          message: 'Capture summaries, formulas, and checklists in Markdown.',
          actionLabel: 'Start Writing',
          actionIcon: Icons.edit_outlined,
          onAction: () => context.push('/topic-notes/${widget.topic.id}'),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: AppSectionLabel('Notes', padding: EdgeInsets.zero),
              ),
              IconButton(
                tooltip: _showPreview ? 'View Raw' : 'View Preview',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _showPreview ? Icons.code_rounded : Icons.visibility_outlined,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
                onPressed: () => setState(() => _showPreview = !_showPreview),
              ),
              TextButton.icon(
                onPressed: () =>
                    context.push('/topic-notes/${widget.topic.id}'),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(18),
            child: _showPreview
                ? MarkdownNotesView(
                    markdown: notes,
                    onToggleChecklist: _toggleChecklist,
                  )
                : Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 13.5,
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
