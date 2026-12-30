import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/review_stage.dart';
import '../../../core/enums/review_status.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/review_schedule.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../providers/topic_stats_provider.dart';
import 'topic_shared_widgets.dart';

class TopicStatsTab extends ConsumerWidget {
  final domain.Topic topic;
  const TopicStatsTab({super.key, required this.topic});

  Future<void> _runScheduleAction(
    BuildContext context,
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not update review schedule. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _reschedule(
    BuildContext context,
    WidgetRef ref,
    ReviewSchedule schedule,
  ) async {
    final now = DateTime.now();
    final initial = schedule.nextReviewDate.toLocal().isBefore(now)
        ? now
        : schedule.nextReviewDate.toLocal();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !context.mounted) return;
    await _runScheduleAction(
      context,
      () => ref
          .read(reviewScheduleRepositoryProvider)
          .rescheduleTo(schedule.id, picked),
      'Rescheduled to ${DateFormat('MMM d, y').format(picked)}.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(topicStatsProvider(topic.id));
    final attemptsAsync = ref.watch(topicReviewAttemptsProvider(topic.id));
    final scheme = Theme.of(context).colorScheme;

    return statsAsync.when(
      data: (stats) {
        final schedule = stats.reviewSchedule;
        final String reviewSubtitle;
        if (schedule == null) {
          reviewSubtitle = 'Complete a focus session to start spaced reviews.';
        } else if (schedule.status == ReviewStatus.completed) {
          reviewSubtitle = 'All spaced-repetition stages completed.';
        } else if (schedule.status == ReviewStatus.paused) {
          reviewSubtitle =
              'Paused at ${schedule.currentStage.displayName} stage.';
        } else {
          reviewSubtitle =
              '${schedule.currentStage.displayName} stage · Due ${formatReviewRelativeDate(schedule.nextReviewDate)}';
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: TopicStatus.values.map((status) {
                        final isSelected = topic.status == status;
                        final (label, activeColor) = switch (status) {
                          TopicStatus.notStarted => (
                              'Not Started',
                              scheme.onSurface,
                            ),
                          TopicStatus.inProgress => (
                              'In Progress',
                              AppColors.warning,
                            ),
                          TopicStatus.completed => (
                              'Completed',
                              AppColors.success,
                            ),
                        };

                        return ChoiceChip(
                          label: Text(
                            label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? activeColor
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: activeColor.withValues(alpha: 0.14),
                          side: BorderSide(
                            color: isSelected
                                ? activeColor.withValues(alpha: 0.45)
                                : scheme.outlineVariant,
                          ),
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
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AppMetricCell(
                      label: 'Study Time',
                      value: formatStudyDuration(stats.totalStudyTimeSeconds),
                    ),
                    AppMetricCell(
                      label: 'Flashcards',
                      value: '${stats.flashcardCount}',
                    ),
                    AppMetricCell(
                      label: 'Reviews',
                      value: '${attemptsAsync.valueOrNull?.length ?? 0}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Review Schedule',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reviewSubtitle,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                    if (schedule != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (schedule.status == ReviewStatus.paused)
                            OutlinedButton.icon(
                              onPressed: () => _runScheduleAction(
                                context,
                                () => ref
                                    .read(reviewScheduleRepositoryProvider)
                                    .resumeSchedule(schedule.id),
                                'Review schedule resumed.',
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 16),
                              label: const Text('Resume'),
                            )
                          else if (schedule.status == ReviewStatus.scheduled)
                            OutlinedButton.icon(
                              onPressed: () => _runScheduleAction(
                                context,
                                () => ref
                                    .read(reviewScheduleRepositoryProvider)
                                    .pauseSchedule(schedule.id),
                                'Review schedule paused.',
                              ),
                              icon: const Icon(Icons.pause_rounded, size: 16),
                              label: const Text('Pause'),
                            ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _reschedule(context, ref, schedule),
                            icon: const Icon(Icons.event_outlined, size: 16),
                            label: const Text('Reschedule'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _runScheduleAction(
                              context,
                              () => ref
                                  .read(reviewScheduleRepositoryProvider)
                                  .resetSchedule(schedule.id),
                              'Schedule reset to 1-day review.',
                            ),
                            icon: const Icon(Icons.restart_alt_rounded, size: 16),
                            label: const Text('Reset'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const AppSectionLabel('Time by Activity'),
              AppCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Column(
                  children: StudyActivityType.values.map((type) {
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
              const SizedBox(height: 24),
              const AppSectionLabel('Review History'),
              attemptsAsync.when(
                data: (attempts) {
                  if (attempts.isEmpty) {
                    return AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No completed reviews yet.',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }
                  return AppListGroup(
                    dividerIndent: 40,
                    children: attempts.map((attempt) {
                      final local = attempt.completedAt.toLocal();
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${attempt.stage.displayName} review',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('MMM d, y · h:mm a')
                                        .format(local),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (attempt.durationSeconds > 0)
                              Text(
                                formatStudyDuration(attempt.durationSeconds),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Text(
                  'Could not load review history.',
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
        title: 'Unable to load stats',
        message: 'Please try again in a moment.',
      ),
    );
  }
}
