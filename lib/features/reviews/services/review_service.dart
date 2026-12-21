import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/enums/review_stage.dart';
import '../../../core/utils/date_utils.dart';

final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService();
});

class ReviewService {
  int stageIntervalDays(ReviewStage stage) {
    switch (stage) {
      case ReviewStage.oneDay:
        return 1;
      case ReviewStage.threeDays:
        return 3;
      case ReviewStage.sevenDays:
        return 7;
      case ReviewStage.thirtyDays:
        return 30;
      case ReviewStage.sixtyDays:
        return 60;
      case ReviewStage.ninetyDays:
        return 90;
    }
  }

  /// Calculates the scheduled date for [stage] using DST-safe calendar days
  /// from [anchor].
  DateTime calculateNextReviewDate(DateTime anchor, ReviewStage stage) {
    return addCalendarDays(anchor, stageIntervalDays(stage));
  }

  /// Calculates the next review date anchored to [anchorDate], ensuring a
  /// freshly completed overdue review is never immediately scheduled in the
  /// past (falls back to tomorrow local calendar date if behind).
  DateTime calculateAnchoredNextReviewDate({
    required DateTime anchorDate,
    required DateTime completedAt,
    required ReviewStage nextStage,
  }) {
    final anchored = calculateNextReviewDate(anchorDate, nextStage);
    final earliestNext = addCalendarDays(startOfLocalDay(completedAt), 1);
    if (startOfLocalDay(anchored).isBefore(earliestNext)) {
      return earliestNext;
    }
    return anchored;
  }

  bool isFinalStage(ReviewStage stage) => stage == ReviewStage.ninetyDays;

  ReviewStage getNextStage(ReviewStage currentStage) {
    final stages = ReviewStage.values;
    final currentIndex = stages.indexOf(currentStage);
    if (currentIndex < stages.length - 1) {
      return stages[currentIndex + 1];
    }
    return currentStage;
  }
}
