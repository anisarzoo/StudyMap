import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../providers/topic_stats_provider.dart';
import 'create_topic_dialog.dart';
import 'topic_dialogs.dart';
import 'topic_shared_widgets.dart';

class TopicOverviewTab extends ConsumerWidget {
  final String topicId;
  const TopicOverviewTab({super.key, required this.topicId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(topicStatsProvider(topicId));
    final topicAsync = ref.watch(topicFutureProvider(topicId));
    final subtopicsAsync = ref.watch(subtopicsProvider(topicId));
    final scheme = Theme.of(context).colorScheme;

    return statsAsync.when(
      data: (stats) {
        final (statusLabel, statusColor) = switch (stats.status) {
          TopicStatus.completed => ('Completed', AppColors.success),
          TopicStatus.inProgress => ('In Progress', AppColors.warning),
          TopicStatus.notStarted => ('Not Started', scheme.onSurfaceVariant),
        };

        final activitiesToShow = StudyActivityType.values
            .where((t) =>
                (stats.activityDurations[t] ?? 0) > 0 ||
                t == StudyActivityType.reading)
            .toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Summary',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        AppStatusPill(label: statusLabel, color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        AppMetricCell(
                          label: 'Study Time',
                          value: formatStudyDuration(stats.totalStudyTimeSeconds),
                        ),
                        AppMetricCell(
                          label: 'Next Review',
                          value: formatReviewRelativeDate(
                            stats.reviewSchedule?.nextReviewDate,
                          ),
                        ),
                        AppMetricCell(
                          label: 'Flashcards',
                          value: '${stats.flashcardCount}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/flashcards/review?topicId=$topicId'),
                      icon: const Icon(Icons.style_outlined, size: 18),
                      label: const Text('Review Cards'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showFlashcardEditorDialog(
                        context,
                        ref,
                        topicId: topicId,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Card'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => StartFocusDialog.show(
                    context,
                    topicId: topicId,
                    initialActivityType: StudyActivityType.revision,
                  ),
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Start Revision Session'),
                ),
              ),
              const SizedBox(height: 28),
              const AppSectionLabel('Activities'),
              AppCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Column(
                  children: activitiesToShow.map((type) {
                    final duration = stats.activityDurations[type] ?? 0;
                    final fraction = stats.totalStudyTimeSeconds > 0
                        ? duration / stats.totalStudyTimeSeconds
                        : 0.0;
                    return TopicActivityBar(
                      label: type.displayName,
                      time: formatStudyDuration(duration),
                      fraction: fraction,
                      color: colorForActivity(type.name),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 28),
              AppSectionLabel(
                'Subtopics',
                actionLabel: topicAsync.valueOrNull != null ? '+ Add' : null,
                onAction: topicAsync.valueOrNull != null
                    ? () {
                        showDialog(
                          context: context,
                          builder: (_) => CreateTopicDialog(
                            sectionId: topicAsync.valueOrNull!.sectionId,
                            parentTopicId: topicId,
                          ),
                        );
                      }
                    : null,
              ),
              subtopicsAsync.when(
                data: (subtopics) {
                  if (subtopics.isEmpty) {
                    return AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Break this topic into smaller subtopics to track finer progress.',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return AppListGroup(
                    dividerIndent: 46,
                    children: subtopics.map((sub) {
                      final (dotColor, icon) = switch (sub.status) {
                        TopicStatus.completed => (
                            AppColors.success,
                            Icons.check_circle_rounded,
                          ),
                        TopicStatus.inProgress => (
                            AppColors.warning,
                            Icons.timelapse_rounded,
                          ),
                        TopicStatus.notStarted => (
                            scheme.onSurfaceVariant.withValues(alpha: 0.65),
                            Icons.radio_button_unchecked_rounded,
                          ),
                      };
                      return InkWell(
                        onTap: () => context.push('/topics/${sub.id}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Icon(icon, color: dotColor, size: 18),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  sub.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: scheme.onSurfaceVariant
                                    .withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Text(
                  'Could not load subtopics.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Unable to load overview',
        message: 'Please try again in a moment.',
      ),
    );
  }
}
