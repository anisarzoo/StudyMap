import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/enums/review_stage.dart';

final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService();
});

class ReviewService {
  DateTime calculateNextReviewDate(DateTime anchor, ReviewStage stage) {
    switch (stage) {
      case ReviewStage.oneDay:
        return anchor.add(const Duration(days: 1));
      case ReviewStage.threeDays:
        return anchor.add(const Duration(days: 3));
      case ReviewStage.sevenDays:
        return anchor.add(const Duration(days: 7));
      case ReviewStage.thirtyDays:
        return anchor.add(const Duration(days: 30));
      case ReviewStage.sixtyDays:
        return anchor.add(const Duration(days: 60));
      case ReviewStage.ninetyDays:
        return anchor.add(const Duration(days: 90));
    }
  }

  ReviewStage getNextStage(ReviewStage currentStage) {
    final stages = ReviewStage.values;
    final currentIndex = stages.indexOf(currentStage);
    if (currentIndex < stages.length - 1) {
      return stages[currentIndex + 1];
    }
    return currentStage; // Max stage
  }
}
