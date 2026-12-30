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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Reviews Queue',
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 24),
        ),
      ),
      body: reviewsAsync.when(
        data: (reviews) {
          if (reviews.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.celebration_rounded,
                    size: 64,
                    color: Colors.amber.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "You're all caught up!",
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No reviews are due right now.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          final overdue = reviews
              .where((r) => startOfLocalDay(r.nextReviewDate).isBefore(todayStart))
              .toList();
          final today = reviews
              .where((r) {
                final day = startOfLocalDay(r.nextReviewDate);
                return !day.isBefore(todayStart) && day.isBefore(tomorrowStart);
              })
              .toList();
          final upcoming = reviews
              .where((r) =>
                  !startOfLocalDay(r.nextReviewDate).isBefore(tomorrowStart))
              .toList();

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              if (overdue.isNotEmpty) ...[
                _buildSectionHeader('OVERDUE', AppColors.error),
                ...overdue.map(
                  (r) => _ReviewCard(
                    review: r,
                    isOverdue: true,
                    today: todayStart,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              if (today.isNotEmpty) ...[
                _buildSectionHeader('TODAY', AppColors.primary),
                ...today.map(
                  (r) => _ReviewCard(
                    review: r,
                    isOverdue: false,
                    today: todayStart,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              if (upcoming.isNotEmpty) ...[
                _buildSectionHeader(
                  'TOMORROW & LATER',
                  Theme.of(context).colorScheme.onSurfaceVariant,
                ),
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
        error: (_, _) => const Center(
          child: Text('Could not load reviews. Please try again.'),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  letterSpacing: 1.5,
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
        ],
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
    if (days == 1) return 'Due tomorrow';
    return 'Due in $days days';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicAsync = ref.watch(topicFutureProvider(review.topicId));
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOverdue
                      ? AppColors.error.withValues(alpha: 0.12)
                      : AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _formatStatus(),
                  style: TextStyle(
                    color: isOverdue ? AppColors.error : AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Stage: ${review.currentStage.displayName}',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Schedule options',
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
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
                            Icon(Icons.event_rounded, size: 18),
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
            ],
          ),
          const SizedBox(height: 16),
          topicAsync.when(
            data: (t) {
              if (t == null) return const Text('Unknown Topic');
              final section =
                  ref.watch(sectionFutureProvider(t.sectionId)).valueOrNull;
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  if (section != null) {
                    context
                        .push('/subjects/${section.subjectId}/topics/${t.id}');
                  } else {
                    context.push('/topics/${t.id}');
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              section?.name ?? 'Section',
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              );
            },
            loading: () => const Text(
              'Loading...',
              style: TextStyle(fontSize: 18),
            ),
            error: (_, _) => const Text('Could not load topic'),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: () {
                    StartFocusDialog.show(
                      context,
                      topicId: review.topicId,
                      initialActivityType: StudyActivityType.revision,
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text(
                    'Focus Review',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: () => _markReviewComplete(context, ref),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.success,
                    side: BorderSide(
                      color: AppColors.success.withValues(alpha: 0.6),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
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
            ? 'Final 90-day review completed!'
            : 'Review complete! Next stage: ${nextStage.displayName}.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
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
