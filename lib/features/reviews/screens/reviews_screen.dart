import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/review_stage.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/review_schedule.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../services/review_service.dart';

final allReviewsProvider = StreamProvider<List<ReviewSchedule>>((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  return repo.watchAllActiveSchedules();
});

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(allReviewsProvider);
    final todayStart = ref.watch(currentLocalDateProvider).valueOrNull ??
        startOfLocalDay(DateTime.now());
    final tomorrowStart = addCalendarDays(todayStart, 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: reviewsAsync.when(
        data: (reviews) {
          if (reviews.isEmpty) {
            return const AppEmptyState(
              icon: Icons.layers_outlined,
              title: "You're all caught up",
              message: 'No spaced-repetition reviews are due right now.',
            );
          }

          final overdue = reviews
              .where((r) => startOfLocalDay(r.nextReviewDate).isBefore(todayStart))
              .toList();
          final today = reviews.where((r) {
            final day = startOfLocalDay(r.nextReviewDate);
            return !day.isBefore(todayStart) && day.isBefore(tomorrowStart);
          }).toList();
          final upcoming = reviews
              .where((r) =>
                  !startOfLocalDay(r.nextReviewDate).isBefore(tomorrowStart))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              if (overdue.isNotEmpty) ...[
                AppSectionLabel('Overdue (${overdue.length})'),
                ...overdue.map(
                  (r) => _ReviewCard(
                    review: r,
                    isOverdue: true,
                    today: todayStart,
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (today.isNotEmpty) ...[
                AppSectionLabel('Today (${today.length})'),
                ...today.map(
                  (r) => _ReviewCard(
                    review: r,
                    isOverdue: false,
                    today: todayStart,
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (upcoming.isNotEmpty) ...[
                AppSectionLabel('Upcoming (${upcoming.length})'),
                ...upcoming.map(
                  (r) => _ReviewCard(
                    review: r,
                    isOverdue: false,
                    today: todayStart,
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load reviews',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  final ReviewSchedule review;
  final bool isOverdue;
  final DateTime today;

  const _ReviewCard({
    required this.review,
    required this.isOverdue,
    required this.today,
  });

  String _formatStatus() {
    final days = calendarDaysBetween(today, review.nextReviewDate);
    if (days < 0) {
      final overdueDays = days.abs();
      return '$overdueDays ${overdueDays == 1 ? 'day' : 'days'} overdue';
    }
    if (days == 0) return 'Due today';
    if (days == 1) return 'Tomorrow';
    return 'In $days days';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicAsync = ref.watch(topicFutureProvider(review.topicId));
    final scheme = Theme.of(context).colorScheme;
    final badgeColor = isOverdue ? AppColors.error : scheme.primary;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppStatusPill(label: _formatStatus(), color: badgeColor),
              const SizedBox(width: 8),
              Text(
                review.currentStage.displayName,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                tooltip: 'Schedule options',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
                onSelected: (value) async {
                  if (value == 'pause') {
                    await _runScheduleOp(
                      context,
                      () => ref
                          .read(reviewScheduleRepositoryProvider)
                          .pauseSchedule(review.id),
                      'Review paused.',
                    );
                  } else if (value == 'reschedule') {
                    await _reschedule(context, ref);
                  } else if (value == 'reset') {
                    await _runScheduleOp(
                      context,
                      () => ref
                          .read(reviewScheduleRepositoryProvider)
                          .resetSchedule(review.id),
                      'Schedule reset to 1-day review.',
                    );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'reschedule',
                    child: Row(
                      children: [
                        Icon(Icons.event_outlined, size: 18),
                        SizedBox(width: 10),
                        Text('Reschedule'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'pause',
                    child: Row(
                      children: [
                        Icon(Icons.pause_rounded, size: 18),
                        SizedBox(width: 10),
                        Text('Pause'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'reset',
                    child: Row(
                      children: [
                        Icon(Icons.restart_alt_rounded, size: 18),
                        SizedBox(width: 10),
                        Text('Reset Schedule'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: topicAsync.when(
              data: (t) {
                if (t == null) return const Text('Unknown Topic');
                final section =
                    ref.watch(sectionFutureProvider(t.sectionId)).valueOrNull;
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    if (section != null) {
                      context.push(
                        '/subjects/${section.subjectId}/topics/${t.id}',
                      );
                    } else {
                      context.push('/topics/${t.id}');
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                section?.name ?? 'Section',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const Text('Loading...'),
              error: (_, _) => const Text('Could not load topic'),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: () {
                      StartFocusDialog.show(
                        context,
                        topicId: review.topicId,
                        initialActivityType: StudyActivityType.revision,
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Start Review'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: () => _markReviewComplete(context, ref),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _runScheduleOp(
    BuildContext context,
    Future<void> Function() op,
    String successMsg,
  ) async {
    try {
      await op();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMsg)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not update schedule. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _reschedule(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final initial = review.nextReviewDate.toLocal().isBefore(now)
        ? now
        : review.nextReviewDate.toLocal();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !context.mounted) return;
    await _runScheduleOp(
      context,
      () => ref
          .read(reviewScheduleRepositoryProvider)
          .rescheduleTo(review.id, picked),
      'Rescheduled to ${DateFormat('MMM d, y').format(picked)}.',
    );
  }

  Future<void> _markReviewComplete(BuildContext context, WidgetRef ref) async {
    try {
      final reviewService = ref.read(reviewServiceProvider);
      final reviewRepo = ref.read(reviewScheduleRepositoryProvider);
      final now = DateTime.now();
      final isFinal = reviewService.isFinalStage(review.currentStage);
      final nextStage = reviewService.getNextStage(review.currentStage);
      final nextDate = reviewService.calculateAnchoredNextReviewDate(
        anchorDate: review.anchorDate,
        completedAt: now,
        nextStage: nextStage,
      );

      await reviewRepo.completeReview(
        schedule: review,
        completedAt: now,
        durationSeconds: 0,
        nextStage: nextStage,
        nextReviewDate: nextDate,
        markCompleted: isFinal,
      );

      if (context.mounted) {
        final msg = isFinal
            ? 'Final 90-day review completed.'
            : 'Review complete. Next: ${nextStage.displayName}.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not mark review complete. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }
}
