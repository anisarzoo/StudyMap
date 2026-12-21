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

  Future<void> _confirmDeleteSection(BuildContext context, WidgetRef ref) async {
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

      final content = (impact.topicCount == 0 &&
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
    final sectionPrefix =
        (sectionIdx >= 0 ? sectionIdx + 1 : 1).toString().padLeft(2, '0');
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => context.pop(),
        ),
        title: sectionAsync.when(
          data: (s) => Text(
            s?.name ?? 'Section',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          loading: () =>
              const Text('Loading...', style: TextStyle(color: Colors.white)),
          error: (_, _) =>
              const Text('Section', style: TextStyle(color: Colors.white)),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) async {
              final section = sectionAsync.valueOrNull;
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
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Rename Section'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => CreateTopicDialog(sectionId: sectionId),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Topic',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: topicsAsync.when(
          data: (topics) {
            final header = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                sectionStatsAsync.when(
                  data: (stats) => _buildProgressCard(context, stats),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Could not load section statistics.'),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text(
                    'Topics',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );

            if (topics.isEmpty) {
              return ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  header,
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No topics yet. Tap + Add Topic to get started.',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                ],
              );
            }

            return ReorderableListView.builder(
              header: header,
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 100),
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
          error: (_, _) => const Center(
            child: Text(
              'Could not load topics. Please try again.',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, SectionStats stats) {
    final progressPct = (stats.progress * 100).toInt();
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.35);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(
                '$progressPct%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: stats.progress,
              backgroundColor: AppColors.success.withValues(alpha: 0.16),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.success),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatMetric(
                'Study Time',
                formatStudyDuration(stats.totalStudyTimeSeconds),
              ),
              Container(width: 1, height: 32, color: dividerColor),
              _buildStatMetric(
                'Completed',
                '${stats.completedTopics}/${stats.totalTopics}',
              ),
              Container(width: 1, height: 32, color: dividerColor),
              _buildStatMetric('Reviews Due', '${stats.reviewsDue}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatMetric(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
      ],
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
    final colorScheme = Theme.of(context).colorScheme;

    String statusLabel = 'Not Started';
    Color statusColor = colorScheme.onSurfaceVariant;
    IconData statusIconData = Icons.radio_button_unchecked;

    statsAsync.whenData((stats) {
      if (stats.status == TopicStatus.completed) {
        statusLabel = 'Completed';
        statusColor = AppColors.success;
        statusIconData = Icons.check_circle_rounded;
      } else if (stats.status == TopicStatus.inProgress) {
        statusLabel = 'In Progress';
        statusColor = AppColors.warning;
        statusIconData = Icons.timelapse_rounded;
      }
    });

    final itemsText = statsAsync.when(
      data: (stats) =>
          '${pluralize(stats.flashcardCount, 'card')} • ${formatStudyDuration(stats.totalStudyTimeSeconds)}',
      loading: () => '...',
      error: (_, _) => 'Unavailable',
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: () =>
              context.push('/subjects/$subjectId/topics/${topic.id}'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    indexStr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        itemsText,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(statusIconData, size: 18, color: statusColor),
                const SizedBox(width: 6),
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
