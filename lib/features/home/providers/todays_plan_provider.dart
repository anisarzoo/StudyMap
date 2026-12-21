import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_provider.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';

class TodaysPlanItem {
  final Topic topic;
  final bool isDueReview;

  const TodaysPlanItem({
    required this.topic,
    required this.isDueReview,
  });
}

final todaysPlanProvider = StreamProvider<List<TodaysPlanItem>>((ref) async* {
  final reviewRepo = ref.watch(reviewScheduleRepositoryProvider);
  final topicRepo = ref.watch(topicRepositoryProvider);
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();

  await for (final dueReviews in reviewRepo.watchDueSchedules(asOf: now)) {
    final plan = <TodaysPlanItem>[];
    final addedTopicIds = <String>{};

    for (final review in dueReviews) {
      final topic = await topicRepo.getTopic(review.topicId);
      if (topic != null && addedTopicIds.add(topic.id)) {
        plan.add(TodaysPlanItem(topic: topic, isDueReview: true));
      }
    }

    final inProgressTopics = await topicRepo.getInProgressTopics();
    for (final topic in inProgressTopics) {
      if (addedTopicIds.add(topic.id)) {
        plan.add(TodaysPlanItem(topic: topic, isDueReview: false));
      }
    }

    yield plan;
  }
});
