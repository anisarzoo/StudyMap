import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../topics/providers/topic_stats_provider.dart';
import '../../topics/widgets/create_topic_dialog.dart';
import '../providers/section_provider.dart';
import '../providers/section_stats_provider.dart';
import '../providers/topic_provider.dart';
import '../widgets/create_section_dialog.dart';

class SectionDetailScreen extends ConsumerWidget {
  final String subjectId;
  final String sectionId;

  const SectionDetailScreen({
    super.key,
    required this.subjectId,
    required this.sectionId,
  });

  Future<void> _confirmDeleteSection(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      final repo = ref.read(sectionRepositoryProvider);
      final impact = await repo.getDeleteImpact(sectionId);
      if (!context.mounted) return;

      final lines = <String>[
        'This will permanently remove:',
        if (impact.topicCount > 0) '• ${pluralize(impact.topicCount, 'topic')}',
        if (impact.flashcardCount > 0)
          '• ${pluralize(impact.flashcardCount, 'flashcard')}',
        if (impact.materialCount > 0)
          '• ${pluralize(impact.materialCount, 'study material')}',
        if (impact.sessionCount > 0)
          '• ${pluralize(impact.sessionCount, 'study session')}',
      ];

      final content =
          (impact.topicCount == 0 &&
              impact.flashcardCount == 0 &&
              impact.materialCount == 0 &&
              impact.sessionCount == 0)
          ? 'This will permanently delete this empty section. Continue?'
          : '${lines.join('\n')}\n\nThis cannot be undone.';

      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Delete Section?'),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        await repo.deleteSection(sectionId);
        if (context.mounted) context.pop();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not delete section. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionAsync = ref.watch(sectionFutureProvider(sectionId));
    final topicsAsync = ref.watch(topicsProvider(sectionId));
    final sectionStatsAsync = ref.watch(sectionStatsProvider(sectionId));
    final sections = ref.watch(sectionsProvider(subjectId)).valueOrNull ?? [];
    final sectionIdx = sections.indexWhere((s) => s.id == sectionId);
    final sectionPrefix = (sectionIdx >= 0 ? sectionIdx + 1 : 1)
        .toString()
        .padLeft(2, '0');
    final scheme = Theme.of(context).colorScheme;
    final section = sectionAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Text(
                sectionPrefix,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                section?.name ?? 'Section',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'rename' && section != null) {
                showDialog(
                  context: context,
                  builder: (_) => CreateSectionDialog(
                    subjectId: subjectId,
                    existingSection: section,
                  ),
                );
              } else if (value == 'delete') {
                await _confirmDeleteSection(context, ref);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 19),
                    SizedBox(width: 12),
                    Text('Rename Section'),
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
                      size: 19,
                    ),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: scheme.outlineVariant),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => CreateTopicDialog(sectionId: sectionId),
          );
        },
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Add Topic'),
      ),
      body: topicsAsync.when(
        data: (topics) {
          final header = Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionStatsAsync.when(
                  data: (stats) => _buildProgressCard(context, stats),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 24),
                const AppSectionLabel('Topics', padding: EdgeInsets.zero),
              ],
            ),
          );

          if (topics.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              children: [
                header,
                const SizedBox(height: 12),
                const AppEmptyState(
                  icon: Icons.article_outlined,
                  title: 'No topics yet',
                  message:
                      'Add a topic to start logging sessions, notes, and cards.',
                ),
              ],
            );
          }

          return ReorderableListView.builder(
            header: header,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
            itemCount: topics.length,
            onReorderItem: (oldIndex, newIndex) {
              final list = List<Topic>.from(topics);
              final item = list.removeAt(oldIndex);
              list.insert(newIndex, item);
              ref.read(topicRepositoryProvider).updateTopicOrders(list);
            },
            itemBuilder: (context, index) {
              final topic = topics[index];
              final topicIndexStr =
                  '$sectionPrefix.${(index + 1).toString().padLeft(2, '0')}';
              return _TopicListCard(
                key: ValueKey(topic.id),
                subjectId: subjectId,
                topic: topic,
                indexStr: topicIndexStr,
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load topics',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, SectionStats stats) {
    final progressPct = (stats.progress * 100).toInt();
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progress',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '$progressPct%',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: stats.progress,
              backgroundColor: scheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
              minHeight: 5.5,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              AppMetricCell(
                label: 'Study Time',
                value: formatStudyDuration(stats.totalStudyTimeSeconds),
              ),
              AppMetricCell(
                label: 'Completed',
                value: '${stats.completedTopics}/${stats.totalTopics}',
              ),
              AppMetricCell(label: 'Reviews Due', value: '${stats.reviewsDue}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopicListCard extends ConsumerWidget {
  final String subjectId;
  final Topic topic;
  final String indexStr;

  const _TopicListCard({
    super.key,
    required this.subjectId,
    required this.topic,
    required this.indexStr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(topicStatsProvider(topic.id));
    final scheme = Theme.of(context).colorScheme;

    String statusLabel = 'Not started';
    Color statusColor = scheme.onSurfaceVariant;
    IconData statusIconData = Icons.radio_button_unchecked_rounded;

    statsAsync.whenData((stats) {
      if (stats.status == TopicStatus.completed) {
        statusLabel = 'Done';
        statusColor = AppColors.success;
        statusIconData = Icons.check_circle_rounded;
      } else if (stats.status == TopicStatus.inProgress) {
        statusLabel = 'In progress';
        statusColor = AppColors.warning;
        statusIconData = Icons.timelapse_rounded;
      }
    });

    final itemsText = statsAsync.when(
      data: (stats) =>
          '${pluralize(stats.flashcardCount, 'card')} · ${formatStudyDuration(stats.totalStudyTimeSeconds)}',
      loading: () => '...',
      error: (_, _) => 'Unavailable',
    );

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: () => context.push('/subjects/$subjectId/topics/${topic.id}'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              indexStr,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topic.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  itemsText,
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
          Tooltip(
            message: statusLabel,
            child: Icon(statusIconData, size: 18, color: statusColor),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}
