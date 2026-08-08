import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';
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
      appBar: AppBar(
        title: const Text('Reviews'),
      ),
      body: reviewsAsync.when(
        data: (reviews) {
          if (reviews.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'You\'re all caught up! 🎉',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  const Text('No reviews are scheduled.'),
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
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (overdue.isNotEmpty) ...[
                _buildSectionHeader(context, 'OVERDUE', Colors.red),
                ...overdue.map((r) => _ReviewCard(review: r)),
                const SizedBox(height: 16),
              ],
              if (today.isNotEmpty) ...[
                _buildSectionHeader(context, 'TODAY', Theme.of(context).primaryColor),
                ...today.map((r) => _ReviewCard(review: r)),
                const SizedBox(height: 16),
              ],
              if (upcoming.isNotEmpty) ...[
                _buildSectionHeader(context, 'UPCOMING', Colors.grey),
                ...upcoming.map((r) => _ReviewCard(review: r)),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.5,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }

}

class _ReviewCard extends ConsumerWidget {
  final ReviewSchedule review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicAsync = ref.watch(topicFutureProvider(review.topicId));

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        title: topicAsync.when(
          data: (t) => Text(t?.name ?? 'Unknown Topic'),
          loading: () => const Text('Loading...'),
          error: (err, stack) => const Text('Error loading topic'),
        ),
        subtitle: Text('Stage: ${review.currentStage.name}'),
        trailing: const Icon(Icons.play_arrow),
        onTap: () {
          StartFocusDialog.show(
            context, 
            review.topicId,
            initialActivityType: StudyActivityType.revision,
          );
        },
      ),
    );
  }
}
