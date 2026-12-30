import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../shared/widgets/app_ui.dart';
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
          SnackBar(content: Text('${subject.name} restored.')),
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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Archived Subjects')),
      body: archivedAsync.when(
        data: (subjects) {
          if (subjects.isEmpty) {
            return const AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'No archived subjects',
              message:
                  'Subjects you archive appear here so you can restore or delete them anytime.',
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: AppListGroup(
              dividerIndent: 56,
              children: subjects.map((subject) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        subject.displayIcon,
                        color: subject.displayColor,
                        size: 22,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              subject.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Archived',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Restore subject',
                        icon: Icon(
                          Icons.unarchive_outlined,
                          color: scheme.primary,
                          size: 20,
                        ),
                        onPressed: () => _restore(context, ref, subject),
                      ),
                      IconButton(
                        tooltip: 'Delete permanently',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
                        onPressed: () =>
                            _confirmDeletePermanently(context, ref, subject),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load archive',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }
}
