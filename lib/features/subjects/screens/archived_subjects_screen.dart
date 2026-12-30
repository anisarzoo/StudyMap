import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';
import '../providers/subject_provider.dart';

class ArchivedSubjectsScreen extends ConsumerWidget {
  const ArchivedSubjectsScreen({super.key});

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    Subject subject,
  ) async {
    try {
      await ref.read(subjectRepositoryProvider).unarchiveSubject(subject.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${subject.name} restored.'),
            backgroundColor: AppColors.success,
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
                fallback: 'Could not restore subject. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeletePermanently(
    BuildContext context,
    WidgetRef ref,
    Subject subject,
  ) async {
    try {
      final repo = ref.read(subjectRepositoryProvider);
      final impact = await repo.getDeleteImpact(subject.id);
      if (!context.mounted) return;

      final lines = <String>[
        'Delete "${subject.name}" permanently?',
        '',
        if (impact.sectionCount > 0)
          '• ${pluralize(impact.sectionCount, 'section')}',
        if (impact.topicCount > 0) '• ${pluralize(impact.topicCount, 'topic')}',
        if (impact.flashcardCount > 0)
          '• ${pluralize(impact.flashcardCount, 'flashcard')}',
        if (impact.materialCount > 0)
          '• ${pluralize(impact.materialCount, 'study material')}',
        if (impact.sessionCount > 0)
          '• ${pluralize(impact.sessionCount, 'study session')}',
        '',
        'This cannot be undone.',
      ];

      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Delete Permanently?'),
          content: Text(lines.join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Delete Forever'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        await repo.deleteSubjectPermanently(subject.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${subject.name} deleted permanently.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not delete subject. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archivedAsync = ref.watch(archivedSubjectsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Archived Subjects',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: archivedAsync.when(
        data: (subjects) {
          if (subjects.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 64,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No archived subjects',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Subjects you archive appear here so you can restore or delete them anytime.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: subjects.length,
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.25),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: Icon(
                    subject.displayIcon,
                    color: subject.displayColor,
                    size: 28,
                  ),
                  title: Text(
                    subject.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Archived',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Restore subject',
                        icon: const Icon(
                          Icons.unarchive_outlined,
                          color: AppColors.primary,
                        ),
                        onPressed: () => _restore(context, ref, subject),
                      ),
                      IconButton(
                        tooltip: 'Delete permanently',
                        icon: const Icon(
                          Icons.delete_forever_outlined,
                          color: AppColors.error,
                        ),
                        onPressed: () =>
                            _confirmDeletePermanently(context, ref, subject),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Could not load archived subjects. Please try again.'),
        ),
      ),
    );
  }
}

