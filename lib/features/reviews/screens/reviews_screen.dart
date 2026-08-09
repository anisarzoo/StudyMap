import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';

import '../../../data/repositories/section_repository.dart';
import '../../../data/models/review_schedule.dart';

final allReviewsProvider = StreamProvider<List<ReviewSchedule>>((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  return repo.watchAllActiveSchedules();
});

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(allReviewsProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Reviews Queue',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 24),
        ),
      ),
      body: reviewsAsync.when(
        data: (reviews) {
          if (reviews.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.celebration_rounded, size: 64, color: Colors.amber.shade400),
                  const SizedBox(height: 16),
                  Text(
                    "You're all caught up! 🎉",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No reviews are due right now.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          final now = DateTime.now();
          final todayStart = DateTime(now.year, now.month, now.day);
          final tomorrowStart = todayStart.add(const Duration(days: 1));

          final overdue = reviews.where((r) => r.nextReviewDate.isBefore(todayStart)).toList();
          final today = reviews.where((r) => !r.nextReviewDate.isBefore(todayStart) && r.nextReviewDate.isBefore(tomorrowStart)).toList();
          final upcoming = reviews.where((r) => !r.nextReviewDate.isBefore(tomorrowStart)).toList();

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              if (overdue.isNotEmpty) ...[
                _buildSectionHeader('OVERDUE', Colors.red.shade400),
                ...overdue.map((r) => _ReviewCard(review: r, isOverdue: true)),
                const SizedBox(height: 24),
              ],
              if (today.isNotEmpty) ...[
                _buildSectionHeader('TODAY', AppColors.primary),
                ...today.map((r) => _ReviewCard(review: r, isOverdue: false)),
                const SizedBox(height: 24),
              ],
              if (upcoming.isNotEmpty) ...[
                _buildSectionHeader('TOMORROW & LATER', Colors.grey.shade600),
                ...upcoming.map((r) => _ReviewCard(review: r, isOverdue: false)),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, stack) => Center(child: Text('Error: $e')),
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
          const Divider(height: 1, color: Colors.black12),
        ],
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  final ReviewSchedule review;
  final bool isOverdue;

  const _ReviewCard({required this.review, required this.isOverdue});

  String _formatStatus() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final reviewDate = DateTime(review.nextReviewDate.year, review.nextReviewDate.month, review.nextReviewDate.day);
    
    if (isOverdue) {
      final days = today.difference(reviewDate).inDays;
      return '$days ${days == 1 ? 'day' : 'days'} overdue';
    } else if (reviewDate == today) {
      return 'Due today';
    } else if (reviewDate == today.add(const Duration(days: 1))) {
      return 'Due tomorrow';
    } else {
      return 'Due in ${reviewDate.difference(today).inDays} days';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicAsync = ref.watch(topicFutureProvider(review.topicId));

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOverdue ? Colors.red.shade50 : AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _formatStatus(),
                  style: TextStyle(
                    color: isOverdue ? Colors.red.shade700 : AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'Stage: ${review.currentStage.name}',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          topicAsync.when(
            data: (t) {
              if (t == null) return const Text('Unknown Topic');
              return Consumer(
                builder: (context, ref, _) {
                  final sectionAsync = ref.watch(sectionFutureProvider(t.sectionId));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      sectionAsync.when(
                        data: (s) => Text(
                          s?.name ?? 'Section',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                        ),
                        loading: () => const SizedBox(),
                        error: (_, stack) => const SizedBox(),
                      ),
                    ],
                  );
                },
              );
            },
            loading: () => const Text('Loading...', style: TextStyle(fontSize: 20)),
            error: (err, stack) => const Text('Error loading topic'),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                StartFocusDialog.show(
                  context, 
                  topicId: review.topicId,
                  initialActivityType: StudyActivityType.revision,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text(
                'Start Review',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
