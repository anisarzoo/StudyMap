import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../providers/section_provider.dart';
import '../providers/topic_provider.dart';
import '../providers/section_stats_provider.dart';
import '../../topics/providers/topic_stats_provider.dart';
import '../../../core/enums/topic_status.dart';
import '../../topics/widgets/create_topic_dialog.dart';
import '../../../data/models/topic.dart';

class SectionDetailScreen extends ConsumerWidget {
  final String subjectId;
  final String sectionId;

  const SectionDetailScreen({
    super.key,
    required this.subjectId,
    required this.sectionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionAsync = ref.watch(sectionFutureProvider(sectionId));
    final topicsAsync = ref.watch(topicsProvider(sectionId));
    final sectionStatsAsync = ref.watch(sectionStatsProvider(sectionId));
    final sections = ref.watch(sectionsProvider(subjectId)).valueOrNull ?? [];
    final sectionIdx = sections.indexWhere((s) => s.id == sectionId);
    final sectionPrefix = (sectionIdx >= 0 ? sectionIdx + 1 : 1).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: sectionAsync.when(
          data: (s) => Text(s?.name ?? 'Section', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18)),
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
                    title: const Text('Delete Section?'),
                    content: const Text('This will permanently delete this section. Continue?'),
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
                  await ref.read(sectionRepositoryProvider).deleteSection(sectionId);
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
            builder: (context) => CreateTopicDialog(sectionId: sectionId),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Topic', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
              sectionStatsAsync.when(
                data: (stats) => _buildProgressCard(context, stats),
                loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
                error: (e, _) => Padding(padding: const EdgeInsets.all(24), child: Center(child: Text('Error loading stats: $e'))),
              ),
              const SizedBox(height: 32),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.0),
                child: Text('Topics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              topicsAsync.when(
                data: (topics) {
                  if (topics.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No topics yet. Tap + Add Topic to get started.')),
                    );
                  }
                  return ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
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
                      final topicIndexStr = '$sectionPrefix.${(index + 1).toString().padLeft(2, '0')}';
                      return Container(
                        key: ValueKey(topic.id),
                        child: _buildTopicCard(context, topic, topicIndexStr),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => const Center(child: Text('Error loading topics', style: TextStyle(color: Colors.red))),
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

  Widget _buildProgressCard(BuildContext context, SectionStats stats) {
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
              _buildStatMetric('Topics', '${stats.totalTopics}'),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildTopicCard(BuildContext context, Topic topic, String indexStr) {
    return Consumer(
      builder: (context, ref, child) {
        final statsAsync = ref.watch(topicStatsProvider(topic.id));
        
        final progressText = statsAsync.when(
          data: (stats) => stats.status == TopicStatus.completed ? '100%' : (stats.status == TopicStatus.inProgress ? '50%' : '0%'),
          loading: () => '...',
          error: (_, _) => '!',
        );
        
        final itemsText = statsAsync.when(
          data: (stats) => '${stats.flashcardCount} cards',
          loading: () => '...',
          error: (_, _) => 'Error',
        );

        Widget statusIcon = const Icon(Icons.radio_button_unchecked, size: 16, color: Colors.grey);
        statsAsync.whenData((stats) {
          if (stats.status == TopicStatus.completed) {
            statusIcon = const Icon(Icons.check_circle_rounded, size: 18, color: Colors.green);
          } else if (stats.status == TopicStatus.inProgress) {
            statusIcon = Icon(Icons.timelapse_rounded, size: 18, color: Colors.amber.shade700);
          }
        });

        return Material(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.hardEdge,
          child: InkWell(
            onTap: () => context.push('/subjects/$subjectId/topics/${topic.id}'),
            child: Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      indexStr,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          itemsText,
                          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  statusIcon,
                  const SizedBox(width: 8),
                  Text(
                    progressText,
                    style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
