import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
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
    final topic = topicAsync.valueOrNull;
    final section = topic != null
        ? ref.watch(sectionFutureProvider(topic.sectionId)).valueOrNull
        : null;
    final subject = section != null
        ? ref.watch(subjectFutureProvider(section.subjectId)).valueOrNull
        : null;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (subject != null) ...[
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: subject.displayColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                topic?.name ?? 'Topic',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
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
                    Icon(Icons.edit_outlined, size: 19),
                    SizedBox(width: 12),
                    Text('Rename Topic'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded,
                        color: AppColors.error, size: 19),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: topic != null
          ? FloatingActionButton.extended(
              onPressed: () {
                StartFocusDialog.show(
                  context,
                  topicId: widget.topicId,
                  initialActivityType: StudyActivityType.reading,
                );
              },
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text('Start Focus'),
            )
          : null,
      body: topicAsync.when(
        data: (loadedTopic) {
          if (loadedTopic == null) {
            return const AppEmptyState(
              icon: Icons.article_outlined,
              title: 'Topic not found',
              message: 'This topic may have been deleted.',
            );
          }

          final hierarchyMeta =
              ref.watch(topicHierarchyMetaProvider(loadedTopic.id)).valueOrNull;
          final breadcrumbParts = <String>[
            if (subject != null) subject.name,
            if (section != null) section.name,
            if (hierarchyMeta != null && hierarchyMeta.ancestorNames.isNotEmpty)
              ...hierarchyMeta.ancestorNames
            else
              loadedTopic.name,
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (breadcrumbParts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Row(
                    children: [
                      if (hierarchyMeta != null &&
                          hierarchyMeta.indexLabel.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Text(
                            hierarchyMeta.indexLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          breadcrumbParts.join('  /  '),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Materials'),
                  Tab(text: 'Notes'),
                  Tab(text: 'Flashcards'),
                  Tab(text: 'Stats'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    TopicOverviewTab(topicId: loadedTopic.id),
                    TopicMaterialsTab(topic: loadedTopic),
                    TopicNotesTab(topic: loadedTopic),
                    TopicFlashcardsTab(topic: loadedTopic),
                    TopicStatsTab(topic: loadedTopic),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load topic',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }
}
