import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/section.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../shared/widgets/app_ui.dart';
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
    final scheme = Theme.of(context).colorScheme;
    final subject = subjectAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (subject != null) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: subject.displayColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                subject?.name ?? 'Subject',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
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
                      'This hides the subject and its reviews, flashcards, and search entries from active views. Study history is preserved.',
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
                    Icon(Icons.edit_outlined, size: 19),
                    SizedBox(width: 12),
                    Text('Edit Subject'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(Icons.archive_outlined,
                        color: AppColors.error, size: 19),
                    SizedBox(width: 12),
                    Text('Archive', style: TextStyle(color: AppColors.error)),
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
            builder: (_) => CreateSectionDialog(subjectId: subjectId),
          );
        },
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Add Section'),
      ),
      body: sectionsAsync.when(
        data: (sections) {
          final accentColor = subject?.displayColor ?? scheme.primary;
          final header = Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                subjectStatsAsync.when(
                  data: (stats) =>
                      _buildProgressCard(context, stats, accentColor),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 24),
                const AppSectionLabel('Sections', padding: EdgeInsets.zero),
              ],
            ),
          );

          if (sections.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              children: [
                header,
                const SizedBox(height: 12),
                const AppEmptyState(
                  icon: Icons.folder_outlined,
                  title: 'No sections yet',
                  message:
                      'Add a section or chapter to start structuring this subject.',
                ),
              ],
            );
          }

          return ReorderableListView.builder(
            header: header,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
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
                accentColor: accentColor,
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load sections',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    BuildContext context,
    SubjectStats stats,
    Color accentColor,
  ) {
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
                'Overall Progress',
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
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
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
              AppMetricCell(
                label: 'Reviews Due',
                value: '${stats.reviewsDue}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExpandableSectionCard extends ConsumerStatefulWidget {
  final String subjectId;
  final Section section;
  final int index;
  final Color accentColor;

  const _ExpandableSectionCard({
    super.key,
    required this.subjectId,
    required this.section,
    required this.index,
    required this.accentColor,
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
    final scheme = Theme.of(context).colorScheme;

    final progressText = statsAsync.when(
      data: (stats) => '${(stats.progress * 100).toInt()}%',
      loading: () => '...',
      error: (_, _) => '—',
    );

    final topicsCountText = topicsAsync.when(
      data: (topics) => pluralize(topics.length, 'topic'),
      loading: () => '...',
      error: (_, _) => '',
    );

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      borderColor: _isExpanded
          ? scheme.primary.withValues(alpha: 0.4)
          : scheme.outlineVariant,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _isExpanded
                          ? widget.accentColor
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      numberStr,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: _isExpanded
                            ? Colors.white
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.section.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '$topicsCountText · $progressText',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    tooltip: 'Open section details',
                    visualDensity: VisualDensity.compact,
                    color: scheme.onSurfaceVariant,
                    onPressed: () {
                      context.push(
                        '/subjects/${widget.subjectId}/sections/${widget.section.id}',
                      );
                    },
                  ),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded) ...[
            Divider(height: 1, color: scheme.outlineVariant),
            topicsAsync.when(
              data: (topics) {
                if (topics.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'No topics yet.',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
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
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add Topic'),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: topics.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 66,
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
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
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text(
                            'Add Topic',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Could not load topics.',
                  style: TextStyle(color: scheme.error, fontSize: 13),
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
    final scheme = Theme.of(context).colorScheme;

    Widget statusIcon = Icon(
      Icons.radio_button_unchecked_rounded,
      size: 16,
      color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
    );
    statsAsync.whenData((stats) {
      if (stats.status == TopicStatus.completed) {
        statusIcon = const Icon(
          Icons.check_circle_rounded,
          size: 17,
          color: AppColors.success,
        );
      } else if (stats.status == TopicStatus.inProgress) {
        statusIcon = const Icon(
          Icons.timelapse_rounded,
          size: 17,
          color: AppColors.warning,
        );
      }
    });

    return InkWell(
      onTap: () => context.push('/subjects/$subjectId/topics/${topic.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(
                topicIndexStr,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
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
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
