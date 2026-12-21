import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/section.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../topics/providers/topic_stats_provider.dart';
import '../../topics/widgets/create_topic_dialog.dart';
import '../providers/section_provider.dart';
import '../providers/section_stats_provider.dart';
import '../providers/subject_stats_provider.dart';
import '../providers/topic_provider.dart';
import '../widgets/create_section_dialog.dart';
import '../widgets/create_subject_dialog.dart';

class SubjectDetailScreen extends ConsumerWidget {
  final String subjectId;
  const SubjectDetailScreen({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider(subjectId));
    final subjectAsync = ref.watch(subjectFutureProvider(subjectId));
    final subjectStatsAsync = ref.watch(subjectStatsProvider(subjectId));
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
        title: subjectAsync.when(
          data: (s) => Text(
            s?.name ?? 'Subject',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          loading: () =>
              const Text('Loading...', style: TextStyle(color: Colors.white)),
          error: (_, _) =>
              const Text('Subject', style: TextStyle(color: Colors.white)),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) async {
              final subject = subjectAsync.valueOrNull;
              if (value == 'edit' && subject != null) {
                showDialog(
                  context: context,
                  builder: (_) =>
                      CreateSubjectDialog(existingSubject: subject),
                );
              } else if (value == 'archive') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    title: const Text('Archive Subject?'),
                    content: const Text(
                      'This will hide the subject and its reviews, flashcards, and search entries from active views. Your study history is preserved.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogCtx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogCtx, true),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                        child: const Text('Archive'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref
                      .read(subjectRepositoryProvider)
                      .archiveSubject(subjectId);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Edit Subject'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(Icons.archive_outlined, color: AppColors.error, size: 20),
                    SizedBox(width: 12),
                    Text('Archive', style: TextStyle(color: AppColors.error)),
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
            builder: (_) => CreateSectionDialog(subjectId: subjectId),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Section',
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
        child: sectionsAsync.when(
          data: (sections) {
            final header = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                subjectStatsAsync.when(
                  data: (stats) => _buildProgressCard(context, stats),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Could not load subject statistics.'),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text(
                    'Sections',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );

            if (sections.isEmpty) {
              return ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  header,
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No sections yet. Tap + Add Section to get started.',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              );
            }

            return ReorderableListView.builder(
              header: header,
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 100),
              itemCount: sections.length,
              onReorderItem: (oldIndex, newIndex) {
                final list = List<Section>.from(sections);
                final item = list.removeAt(oldIndex);
                list.insert(newIndex, item);
                ref.read(sectionRepositoryProvider).updateSectionOrders(list);
              },
              itemBuilder: (context, index) {
                final section = sections[index];
                return _ExpandableSectionCard(
                  key: ValueKey(section.id),
                  subjectId: subjectId,
                  section: section,
                  index: index,
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Text(
              'Could not load sections. Please try again.',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, SubjectStats stats) {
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

class _ExpandableSectionCard extends ConsumerStatefulWidget {
  final String subjectId;
  final Section section;
  final int index;

  const _ExpandableSectionCard({
    super.key,
    required this.subjectId,
    required this.section,
    required this.index,
  });

  @override
  ConsumerState<_ExpandableSectionCard> createState() =>
      _ExpandableSectionCardState();
}

class _ExpandableSectionCardState
    extends ConsumerState<_ExpandableSectionCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final numberStr = (widget.index + 1).toString().padLeft(2, '0');
    final statsAsync = ref.watch(sectionStatsProvider(widget.section.id));
    final topicsAsync = ref.watch(topicsProvider(widget.section.id));
    final colorScheme = Theme.of(context).colorScheme;

    final progressText = statsAsync.when(
      data: (stats) => '${(stats.progress * 100).toInt()}%',
      loading: () => '...',
      error: (_, _) => '!',
    );

    final topicsCountText = topicsAsync.when(
      data: (topics) => pluralize(topics.length, 'topic'),
      loading: () => '...',
      error: (_, _) => '',
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isExpanded
              ? AppColors.primary.withValues(alpha: 0.35)
              : Theme.of(context).dividerColor.withValues(alpha: 0.25),
          width: _isExpanded ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(16),
              bottom: Radius.circular(_isExpanded ? 0 : 16),
            ),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _isExpanded
                          ? AppColors.primary
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      numberStr,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _isExpanded
                            ? Colors.white
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.section.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$topicsCountText • $progressText',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    tooltip: 'Open section details',
                    visualDensity: VisualDensity.compact,
                    color: colorScheme.onSurfaceVariant,
                    onPressed: () {
                      context.push(
                        '/subjects/${widget.subjectId}/sections/${widget.section.id}',
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded) ...[
            Divider(
              height: 1,
              color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
            ),
            topicsAsync.when(
              data: (topics) {
                if (topics.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'No topics in this section yet.',
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => CreateTopicDialog(
                                sectionId: widget.section.id,
                              ),
                            );
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text(
                            'Add Topic',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: topics.length,
                      itemBuilder: (context, topicIndex) {
                        final topic = topics[topicIndex];
                        final topicIndexStr =
                            '$numberStr.${(topicIndex + 1).toString().padLeft(2, '0')}';
                        return _TopicTreeItem(
                          subjectId: widget.subjectId,
                          topic: topic,
                          topicIndexStr: topicIndexStr,
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        bottom: 8,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => CreateTopicDialog(
                                sectionId: widget.section.id,
                              ),
                            );
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text(
                            'Add Topic',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (_, _) => const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: Text(
                    'Could not load topics.',
                    style: TextStyle(color: AppColors.error, fontSize: 13),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TopicTreeItem extends ConsumerWidget {
  final String subjectId;
  final Topic topic;
  final String topicIndexStr;

  const _TopicTreeItem({
    required this.subjectId,
    required this.topic,
    required this.topicIndexStr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(topicStatsProvider(topic.id));
    final colorScheme = Theme.of(context).colorScheme;

    Widget statusIcon = Icon(
      Icons.radio_button_unchecked,
      size: 16,
      color: colorScheme.onSurfaceVariant,
    );
    statsAsync.whenData((stats) {
      if (stats.status == TopicStatus.completed) {
        statusIcon = const Icon(
          Icons.check_circle_rounded,
          size: 18,
          color: AppColors.success,
        );
      } else if (stats.status == TopicStatus.inProgress) {
        statusIcon = const Icon(
          Icons.timelapse_rounded,
          size: 18,
          color: AppColors.warning,
        );
      }
    });

    return InkWell(
      onTap: () => context.push('/subjects/$subjectId/topics/${topic.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 44,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                topicIndexStr,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                topic.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 8),
            statusIcon,
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}
