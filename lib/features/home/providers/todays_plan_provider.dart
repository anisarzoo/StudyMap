import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/topic.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';

final todaysPlanProvider = FutureProvider<List<Topic>>((ref) async {
  final reviewRepo = ref.watch(reviewScheduleRepositoryProvider);
  final topicRepo = ref.watch(topicRepositoryProvider);

  final List<Topic> plan = [];
  final Set<String> addedTopicIds = {};

  // 1. Due Reviews
  final dueReviews = await reviewRepo.watchDueSchedules().first;
  for (final review in dueReviews) {
    final topic = await topicRepo.getTopic(review.topicId);
    if (topic != null && !addedTopicIds.contains(topic.id)) {
      plan.add(topic);
      addedTopicIds.add(topic.id);
    }
  }

  // 2. In Progress Topics
  final inProgressTopics = await topicRepo.getInProgressTopics();
  for (final topic in inProgressTopics) {
    if (!addedTopicIds.contains(topic.id)) {
      plan.add(topic);
      addedTopicIds.add(topic.id);
    }
  }

  return plan;
});
