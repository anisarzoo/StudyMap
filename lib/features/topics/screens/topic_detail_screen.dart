import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../widgets/create_topic_dialog.dart';
import '../widgets/topic_flashcards_tab.dart';
import '../widgets/topic_materials_tab.dart';
import '../widgets/topic_notes_tab.dart';
import '../widgets/topic_overview_tab.dart';
import '../widgets/topic_stats_tab.dart';

final topicHierarchyMetaProvider = FutureProvider.family<
    ({String indexLabel, List<String> ancestorNames}), String>(
  (ref, topicId) async {
    final repo = ref.watch(topicRepositoryProvider);
    final topic = await repo.getTopic(topicId);
    if (topic == null) {
      return (indexLabel: '', ancestorNames: const <String>[]);
    }
    final indexLabel = await repo.computeDisplayIndex(topic);
    final ancestors = await repo.getTopicAncestors(topicId);
    return (
      indexLabel: indexLabel,
      ancestorNames: ancestors.map((t) => t.name).toList(),
    );
  },
);

class TopicDetailScreen extends ConsumerStatefulWidget {
  final String topicId;
  const TopicDetailScreen({super.key, required this.topicId});

  @override
  ConsumerState<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends ConsumerState<TopicDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteTopic() async {
    try {
      final repo = ref.read(topicRepositoryProvider);
      final impact = await repo.getDeleteImpact(widget.topicId);
      if (!mounted) return;

      final lines = <String>[
        'This will permanently remove:',
        if (impact.subtopicCount > 0)
          '• ${pluralize(impact.subtopicCount, 'subtopic')}',
        if (impact.flashcardCount > 0)
          '• ${pluralize(impact.flashcardCount, 'flashcard')}',
        if (impact.materialCount > 0)
          '• ${pluralize(impact.materialCount, 'study material')}',
        if (impact.sessionCount > 0)
          '• ${pluralize(impact.sessionCount, 'study session')}',
      ];

      final content = (impact.subtopicCount == 0 &&
              impact.flashcardCount == 0 &&
              impact.materialCount == 0 &&
              impact.sessionCount == 0)
          ? 'This will permanently delete this topic and its review schedule. Continue?'
          : '${lines.join('\n')}\n• Its review schedule & notes\n\nThis cannot be undone.';

      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Delete Topic?'),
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
        await repo.deleteTopic(widget.topicId);
        if (mounted) context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not delete topic. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicAsync = ref.watch(topicFutureProvider(widget.topicId));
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
        title: topicAsync.when(
          data: (t) => Text(
            t?.name ?? 'Topic Details',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          loading: () =>
              const Text('Loading...', style: TextStyle(color: Colors.white)),
          error: (_, _) =>
              const Text('Topic', style: TextStyle(color: Colors.white)),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) async {
              final topic = topicAsync.valueOrNull;
              if (value == 'rename' && topic != null) {
                showDialog(
                  context: context,
                  builder: (_) => CreateTopicDialog(
                    sectionId: topic.sectionId,
                    existingTopic: topic,
                  ),
                );
              } else if (value == 'delete') {
                await _confirmDeleteTopic();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Rename Topic'),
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
      floatingActionButton: topicAsync.valueOrNull != null
          ? FloatingActionButton.extended(
              onPressed: () {
                StartFocusDialog.show(
                  context,
                  topicId: widget.topicId,
                  initialActivityType: StudyActivityType.reading,
                );
              },
              backgroundColor: AppColors.primary,
              elevation: 4,
              icon: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 24,
              ),
              label: const Text(
                'Start Focus',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: topicAsync.when(
        data: (topic) {
          if (topic == null) {
            return Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: const Center(child: Text('Topic not found.')),
            );
          }

          final section =
              ref.watch(sectionFutureProvider(topic.sectionId)).valueOrNull;
          final subject = section != null
              ? ref.watch(subjectFutureProvider(section.subjectId)).valueOrNull
              : null;
          final hierarchyMeta =
              ref.watch(topicHierarchyMetaProvider(topic.id)).valueOrNull;
          final breadcrumbParts = <String>[
            if (subject != null) subject.name,
            if (section != null) section.name,
            if (hierarchyMeta != null && hierarchyMeta.ancestorNames.isNotEmpty)
              ...hierarchyMeta.ancestorNames
            else
              topic.name,
          ];

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              children: [
                if (breadcrumbParts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 14,
                      left: 20,
                      right: 20,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (hierarchyMeta != null &&
                            hierarchyMeta.indexLabel.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              hierarchyMeta.indexLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            breadcrumbParts.join(' → '),
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  tabs: const [
                    Tab(text: 'Overview'),
                    Tab(text: 'Materials'),
                    Tab(text: 'Notes'),
                    Tab(text: 'Flashcards'),
                    Tab(text: 'Stats'),
                  ],
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      TopicOverviewTab(topicId: topic.id),
                      TopicMaterialsTab(topic: topic),
                      TopicNotesTab(topic: topic),
                      TopicFlashcardsTab(topic: topic),
                      TopicStatsTab(topic: topic),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
        error: (_, _) => Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: const Center(
            child: Text('Could not load topic. Please try again.'),
          ),
        ),
      ),
    );
  }
}
