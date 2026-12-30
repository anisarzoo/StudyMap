import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/duration_utils.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../providers/subject_provider.dart';
import '../providers/subject_stats_provider.dart';
import '../widgets/create_subject_dialog.dart';

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subjects'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: 'Create subject',
            icon: const Icon(Icons.add_rounded),
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => const CreateSubjectDialog(),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: subjectsAsync.when(
        data: (subjects) {
          if (subjects.isEmpty) {
            return AppEmptyState(
              icon: Icons.book_outlined,
              title: 'No subjects yet',
              message:
                  'Create your first subject to organize chapters, topics, notes, and flashcards.',
              actionLabel: 'Create Subject',
              actionIcon: Icons.add_rounded,
              onAction: () {
                showDialog(
                  context: context,
                  builder: (_) => const CreateSubjectDialog(),
                );
              },
            );
          }
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            itemCount: subjects.length,
            onReorderItem: (oldIndex, newIndex) {
              final list = List<Subject>.from(subjects);
              final item = list.removeAt(oldIndex);
              list.insert(newIndex, item);
              ref.read(subjectRepositoryProvider).updateSubjectOrders(list);
            },
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return _SubjectCard(
                key: ValueKey(subject.id),
                subject: subject,
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load subjects',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }
}

class _SubjectCard extends ConsumerWidget {
  final Subject subject;

  const _SubjectCard({super.key, required this.subject});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseColor = subject.displayColor;
    final statsAsync = ref.watch(subjectStatsProvider(subject.id));
    final scheme = Theme.of(context).colorScheme;

    final progress = statsAsync.when(
      data: (stats) => stats.progress,
      loading: () => 0.0,
      error: (_, _) => 0.0,
    );

    final metaLabel = statsAsync.when(
      data: (stats) =>
          '${formatStudyDuration(stats.totalStudyTimeSeconds)} · ${stats.completedTopics}/${stats.totalTopics} topics',
      loading: () => '...',
      error: (_, _) => 'Unavailable',
    );

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      onTap: () => context.go('/subjects/${subject.id}'),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: baseColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(subject.displayIcon, color: baseColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        subject.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: scheme.surfaceContainerHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(baseColor),
                    minHeight: 4.5,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  metaLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}
