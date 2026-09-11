import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/section_provider.dart';
import '../providers/section_stats_provider.dart';
import '../providers/subject_stats_provider.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/models/section.dart';
import '../../../data/models/topic.dart';
import '../widgets/create_section_dialog.dart';
import '../../topics/widgets/create_topic_dialog.dart';
import '../providers/topic_provider.dart';
import '../../topics/providers/topic_stats_provider.dart';
import '../../../core/enums/topic_status.dart';
import '../../../app/theme/app_colors.dart';

class SubjectDetailScreen extends ConsumerWidget {
  final String subjectId;
  const SubjectDetailScreen({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider(subjectId));
    final subjectAsync = ref.watch(subjectFutureProvider(subjectId));
    final subjectStatsAsync = ref.watch(subjectStatsProvider(subjectId));

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: subjectAsync.when(
          data: (s) => Text(s?.name ?? 'Subject', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18)),
          loading: () => const Text('Loading...', style: TextStyle(color: Colors.white)),
          error: (_, stack) => const Text('Error', style: TextStyle(color: Colors.white)),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) async {
              if (value == 'delete') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Subject?'),
                    content: const Text('This will archive the subject and hide it from your list. Continue?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true), 
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref.read(subjectRepositoryProvider).archiveSubject(subjectId);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: Colors.red)),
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
            builder: (context) => CreateSectionDialog(subjectId: subjectId),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Section', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              subjectStatsAsync.when(
                data: (stats) => _buildProgressCard(context, stats),
                loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
                error: (e, _) => Padding(padding: const EdgeInsets.all(24), child: Center(child: Text('Error loading stats: $e'))),
              ),
              const SizedBox(height: 32),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.0),
                child: Text('Sections', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              sectionsAsync.when(
                data: (sections) {
                  if (sections.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No sections yet. Tap + Add Section to get started.', style: TextStyle())),
                    );
                  }
                  return ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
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
                      // Wrap _buildSectionCard in a widget with a key
                      return Container(
                        key: ValueKey(section.id),
                        child: _ExpandableSectionCard(
                          subjectId: subjectId,
                          section: section,
                          index: index,
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => const Center(child: Text('Error loading sections', style: TextStyle(color: Colors.red))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(int seconds) {
    if (seconds == 0) return '0m';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  Widget _buildProgressCard(BuildContext context, SubjectStats stats) {
    final progressPct = (stats.progress * 100).toInt();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Progress', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text('$progressPct%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: stats.progress,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade400),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatMetric('Study Time', _formatDuration(stats.totalStudyTimeSeconds)),
              Container(width: 1, height: 32, color: Colors.grey.shade300),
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
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }
}

class _ExpandableSectionCard extends ConsumerStatefulWidget {
  final String subjectId;
  final Section section;
  final int index;

  const _ExpandableSectionCard({
    required this.subjectId,
    required this.section,
    required this.index,
  });

  @override
  ConsumerState<_ExpandableSectionCard> createState() => _ExpandableSectionCardState();
}

class _ExpandableSectionCardState extends ConsumerState<_ExpandableSectionCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final numberStr = (widget.index + 1).toString().padLeft(2, '0');
    final statsAsync = ref.watch(sectionStatsProvider(widget.section.id));
    final topicsAsync = ref.watch(topicsProvider(widget.section.id));

    final progressText = statsAsync.when(
      data: (stats) => '${(stats.progress * 100).toInt()}%',
      loading: () => '...',
      error: (_, _) => '!',
    );

    final topicsCountText = topicsAsync.when(
      data: (topics) => '${topics.length} ${topics.length == 1 ? 'topic' : 'topics'}',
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
              ? AppColors.primary.withValues(alpha: 0.3)
              : Colors.grey.withValues(alpha: 0.15),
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
          // Section Header Row
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(16),
              bottom: Radius.circular(_isExpanded ? 0 : 16),
            ),
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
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
                          : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      numberStr,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _isExpanded
                            ? Colors.white
                            : Theme.of(context).colorScheme.onSurfaceVariant,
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
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$topicsCountText • $progressText',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    tooltip: 'Open section details',
                    visualDensity: VisualDensity.compact,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    onPressed: () {
                      context.push('/subjects/${widget.subjectId}/sections/${widget.section.id}');
                    },
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Collapsible Topics Tree
          if (_isExpanded) ...[
            Divider(height: 1, color: Colors.grey.withValues(alpha: 0.15)),
            topicsAsync.when(
              data: (topics) {
                if (topics.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    child: Row(
                      children: [
                        Text(
                          'No topics in this section yet.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => CreateTopicDialog(sectionId: widget.section.id),
                            );
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Topic', style: TextStyle(fontSize: 12)),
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
                        final topicIndexStr = '$numberStr.${(topicIndex + 1).toString().padLeft(2, '0')}';

                        return _TopicTreeItem(
                          subjectId: widget.subjectId,
                          topic: topic,
                          topicIndexStr: topicIndexStr,
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => CreateTopicDialog(sectionId: widget.section.id),
                            );
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Topic', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(16.0),
                child: Center(child: Text('Error loading topics', style: TextStyle(color: Colors.red.shade400, fontSize: 13))),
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

    Widget statusIcon = const Icon(Icons.radio_button_unchecked, size: 16, color: Colors.grey);
    statsAsync.whenData((stats) {
      if (stats.status == TopicStatus.completed) {
        statusIcon = const Icon(Icons.check_circle_rounded, size: 18, color: Colors.green);
      } else if (stats.status == TopicStatus.inProgress) {
        statusIcon = Icon(Icons.timelapse_rounded, size: 18, color: Colors.amber.shade700);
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
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                topicIndexStr,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                topic.name,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            statusIcon,
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
