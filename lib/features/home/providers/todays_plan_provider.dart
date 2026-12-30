import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_provider.dart';
import '../../../data/models/section.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';

class TodaysPlanItem {
  final Subject subject;
  final Section section;
  final Topic topic;
  final bool isDueReview;

  const TodaysPlanItem({
    required this.subject,
    required this.section,
    required this.topic,
    required this.isDueReview,
  });
}

final todaysPlanProvider = StreamProvider<List<TodaysPlanItem>>((ref) async* {
  final reviewRepo = ref.watch(reviewScheduleRepositoryProvider);
  final topicRepo = ref.watch(topicRepositoryProvider);
  final sectionRepo = ref.watch(sectionRepositoryProvider);
  final subjectRepo = ref.watch(subjectRepositoryProvider);
  final now = ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();

  await for (final dueReviews in reviewRepo.watchDueSchedules(asOf: now)) {
    final plan = <TodaysPlanItem>[];
    final addedTopicIds = <String>{};

    Future<void> tryAdd(Topic topic, {required bool isDueReview}) async {
      if (!addedTopicIds.add(topic.id)) return;
      final section = await sectionRepo.getSection(topic.sectionId);
      if (section == null) return;
      final subject = await subjectRepo.getSubject(section.subjectId);
      if (subject == null || subject.isArchived) return;
      plan.add(
        TodaysPlanItem(
          subject: subject,
          section: section,
          topic: topic,
          isDueReview: isDueReview,
        ),
      );
    }

    for (final review in dueReviews) {
      final topic = await topicRepo.getTopic(review.topicId);
      if (topic != null) {
        await tryAdd(topic, isDueReview: true);
      }
    }

    final inProgressTopics = await topicRepo.getInProgressTopics();
    for (final topic in inProgressTopics) {
      await tryAdd(topic, isDueReview: false);
    }

    yield plan;
  }
});
