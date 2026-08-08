import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/models/review_schedule.dart';

final dueReviewsProvider = StreamProvider<List<ReviewSchedule>>((ref) {
  final repo = ref.watch(reviewScheduleRepositoryProvider);
  return repo.watchDueSchedules();
});

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(dueReviewsProvider);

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
                  const Text('No reviews are due right now.'),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final review = reviews[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text('Review Due (Topic ${review.topicId})'),
                  subtitle: Text('Stage: ${review.currentStage.name}'),
                  trailing: const Icon(Icons.play_arrow),
                  onTap: () {
                    // TODO: Start Review Session
                  },
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
