import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/flashcard_status.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../data/repositories/flashcard_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../flashcards/providers/flashcards_provider.dart';
import 'topic_dialogs.dart';

class TopicFlashcardsTab extends ConsumerWidget {
  final domain.Topic topic;
  const TopicFlashcardsTab({super.key, required this.topic});

  Future<void> _importCsv(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'tsv', 'txt'],
      );
      if (result.isEmpty || result.first.path == null || !context.mounted) {
        return;
      }

      final raw = await File(result.first.path!).readAsString();
      final count = await ref
          .read(flashcardRepositoryProvider)
          .importFlashcardsFromCsv(topicId: topic.id, csvContent: raw);

      if (!context.mounted) return;
      if (count == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No valid rows found. Use columns: front,back[,hint].',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported $count ${count == 1 ? 'flashcard' : 'flashcards'}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not import flashcards. Please check the file.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flashcardsAsync = ref.watch(topicFlashcardsProvider(topic.id));

    return flashcardsAsync.when(
      data: (cards) {
        if (cards.isEmpty) {
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              children: [
                AppEmptyState(
                  icon: Icons.style_outlined,
                  title: 'No flashcards yet',
                  message:
                      'Create cards for definitions, formulas, and active recall.',
                  actionLabel: 'Add Flashcard',
                  actionIcon: Icons.add_rounded,
                  onAction: () => showFlashcardEditorDialog(
                    context,
                    ref,
                    topicId: topic.id,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _importCsv(context, ref),
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('Import CSV / TSV'),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  '${cards.length} ${cards.length == 1 ? 'card' : 'cards'}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          context.push('/flashcards/review?topicId=${topic.id}'),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Practice'),
                    ),
                    TextButton.icon(
                      onPressed: () => _importCsv(context, ref),
                      icon: const Icon(Icons.upload_file_rounded, size: 17),
                      label: const Text('Import'),
                    ),
                    TextButton.icon(
                      onPressed: () => showFlashcardEditorDialog(
                        context,
                        ref,
                        topicId: topic.id,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...cards.map((card) => _TopicFlashcardItem(
                  card: card,
                  topicId: topic.id,
                )),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Unable to load flashcards',
        message: 'Please try again in a moment.',
      ),
    );
  }
}

class _TopicFlashcardItem extends ConsumerStatefulWidget {
  final Flashcard card;
  final String topicId;

  const _TopicFlashcardItem({required this.card, required this.topicId});

  @override
  ConsumerState<_TopicFlashcardItem> createState() =>
      _TopicFlashcardItemState();
}

class _TopicFlashcardItemState extends ConsumerState<_TopicFlashcardItem> {
  bool _isExpanded = false;

  (Color, String) _badgeForStatus(FlashcardStatus status) {
    switch (status) {
      case FlashcardStatus.mastered:
        return (AppColors.success, 'Mastered');
      case FlashcardStatus.review:
        return (AppColors.primary, 'Review');
      case FlashcardStatus.learning:
        return (AppColors.warning, 'Learning');
      case FlashcardStatus.newCard:
        return (AppColors.info, 'New');
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Flashcard?'),
        content: const Text('Are you sure you want to delete this card?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ref
            .read(flashcardRepositoryProvider)
            .deleteFlashcard(widget.card.id);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                userFriendlyError(
                  e,
                  fallback: 'Could not delete flashcard. Please try again.',
                ),
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeText) = _badgeForStatus(widget.card.status);
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      onTap: () => setState(() => _isExpanded = !_isExpanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppStatusPill(label: badgeText, color: badgeColor),
              const Spacer(),
              Icon(
                _isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: scheme.onSurfaceVariant,
                size: 19,
              ),
              PopupMenuButton<String>(
                tooltip: 'Card options',
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: scheme.onSurfaceVariant,
                  size: 19,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    showFlashcardEditorDialog(
                      context,
                      ref,
                      topicId: widget.topicId,
                      existing: widget.card,
                    );
                  } else if (value == 'delete') {
                    _confirmDelete();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Delete',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              widget.card.front,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
            ),
          ),
          if (_isExpanded) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 12, bottom: 10),
              child: Divider(height: 1, color: scheme.outlineVariant),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                widget.card.back,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
            if (widget.card.hint != null &&
                widget.card.hint!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  'Hint: ${widget.card.hint!}',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
