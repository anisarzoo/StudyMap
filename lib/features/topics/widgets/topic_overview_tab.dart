import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../providers/topic_stats_provider.dart';
import 'topic_dialogs.dart';
import 'topic_shared_widgets.dart';

class TopicOverviewTab extends ConsumerWidget {
  final String topicId;
  const TopicOverviewTab({super.key, required this.topicId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(topicStatsProvider(topicId));
    final colorScheme = Theme.of(context).colorScheme;

    return statsAsync.when(
      data: (stats) {
        final String statusLabel;
        final Color statusColor;
        switch (stats.status) {
          case TopicStatus.completed:
            statusLabel = 'Completed';
            statusColor = AppColors.success;
            break;
          case TopicStatus.inProgress:
            statusLabel = 'In Progress';
            statusColor = AppColors.warning;
            break;
          case TopicStatus.notStarted:
            statusLabel = 'Not Started';
            statusColor = AppColors.info;
            break;
        }

        final activitiesToShow = StudyActivityType.values
            .where((t) =>
                (stats.activityDurations[t] ?? 0) > 0 ||
                t == StudyActivityType.reading)
            .toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TopicInfoBox(
                      title: 'Status',
                      value: statusLabel,
                      icon: Icons.flag_rounded,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TopicInfoBox(
                      title: 'Study Time',
                      value: formatStudyDuration(stats.totalStudyTimeSeconds),
                      icon: Icons.timer_rounded,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TopicInfoBox(
                      title: 'Next Review',
                      value: formatReviewRelativeDate(
                        stats.reviewSchedule?.nextReviewDate,
                      ),
                      icon: Icons.calendar_month_rounded,
                      color: Colors.purple.shade400,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TopicInfoBox(
                      title: 'Flashcards',
                      value: pluralize(stats.flashcardCount, 'Card'),
                      icon: Icons.style_rounded,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              const Text(
                'Activities',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...activitiesToShow.map((type) {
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
              }),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/flashcards/review?topicId=$topicId'),
                      icon: const Icon(
                        Icons.style,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      label: const Text(
                        'Review Cards',
                        style: TextStyle(color: AppColors.primary),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: colorScheme.outline.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showFlashcardEditorDialog(
                        context,
                        ref,
                        topicId: topicId,
                      ),
                      icon: const Icon(
                        Icons.add,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      label: const Text(
                        'Add Card',
                        style: TextStyle(color: AppColors.primary),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: colorScheme.outline.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(
        child: Text('Could not load topic overview. Please try again.'),
      ),
    );
  }
}

