import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';
import '../providers/subject_provider.dart';
import '../providers/subject_stats_provider.dart';
import '../widgets/create_subject_dialog.dart';

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectsAsync = ref.watch(subjectsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Subjects',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
        leading: IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Search',
          onPressed: () => context.push('/search'),
        ),
        actions: [
          IconButton(
            tooltip: 'Create subject',
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: AppColors.primary, size: 20),
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => const CreateSubjectDialog(),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: subjectsAsync.when(
        data: (subjects) {
          if (subjects.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.library_books_rounded,
                      size: 64,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No subjects yet',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create your first subject and start building your study universe.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => const CreateSubjectDialog(),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Create Subject'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ReorderableListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16),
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
        error: (_, _) => const Center(
          child: Text('Could not load subjects. Please try again.'),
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
    final colorScheme = Theme.of(context).colorScheme;

    final progress = statsAsync.when(
      data: (stats) => stats.progress,
      loading: () => 0.0,
      error: (_, _) => 0.0,
    );

    final studyTimeLabel = statsAsync.when(
      data: (stats) =>
          '${formatStudyDuration(stats.totalStudyTimeSeconds)} study time',
      loading: () => '...',
      error: (_, _) => 'Unavailable',
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.go('/subjects/${subject.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(subject.displayIcon, color: baseColor, size: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            '${(progress * 100).toInt()}%',
                            style: TextStyle(
                              color: baseColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'completed',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: baseColor.withValues(alpha: 0.16),
                          valueColor: AlwaysStoppedAnimation<Color>(baseColor),
                          minHeight: 4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        studyTimeLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
