import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/review_stage.dart';
import '../../../core/enums/review_status.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../data/repositories/topic_repository.dart';
import '../providers/topic_stats_provider.dart';
import 'topic_shared_widgets.dart';

class TopicStatsTab extends ConsumerWidget {
  final domain.Topic topic;
  const TopicStatsTab({super.key, required this.topic});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(topicStatsProvider(topic.id));
    final colorScheme = Theme.of(context).colorScheme;

    return statsAsync.when(
      data: (stats) {
        final schedule = stats.reviewSchedule;
        final String reviewSubtitle;
        if (schedule == null) {
          reviewSubtitle =
              'No review scheduled yet. Complete a session to schedule.';
        } else if (schedule.status == ReviewStatus.completed) {
          reviewSubtitle = 'All spaced-repetition stages completed.';
        } else {
          reviewSubtitle =
              'Stage: ${schedule.currentStage.displayName} • Due ${formatReviewRelativeDate(schedule.nextReviewDate)}';
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Topic Status',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: TopicStatus.values.map((status) {
                        final isSelected = topic.status == status;
                        String label = 'Not Started';
                        Color activeColor = Colors.blueGrey;
                        if (status == TopicStatus.inProgress) {
                          label = 'In Progress';
                          activeColor = AppColors.warning;
                        } else if (status == TopicStatus.completed) {
                          label = 'Completed';
                          activeColor = AppColors.success;
                        }

                        return ChoiceChip(
                          label: Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? Colors.white
                                  : colorScheme.onSurface,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: activeColor,
                          showCheckmark: false,
                          onSelected: (selected) async {
                            if (selected && topic.status != status) {
                              try {
                                await ref
                                    .read(topicRepositoryProvider)
                                    .updateTopic(topic.copyWith(status: status));
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        userFriendlyError(
                                          e,
                                          fallback:
                                              'Could not update topic status.',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              }
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TopicInfoBox(
                      title: 'Total Study Time',
                      value: formatStudyDuration(stats.totalStudyTimeSeconds),
                      icon: Icons.timer_rounded,
                      color: AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TopicInfoBox(
                      title: 'Flashcards',
                      value: pluralize(stats.flashcardCount, 'card'),
                      icon: Icons.style_rounded,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.purple.shade400,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Review Schedule',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reviewSubtitle,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Time by Study Activity',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...StudyActivityType.values.map((type) {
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
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(
        child: Text('Could not load topic statistics. Please try again.'),
      ),
    );
  }
}

