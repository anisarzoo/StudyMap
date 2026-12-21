import 'package:flutter_test/flutter_test.dart';
import 'package:studymap/core/enums/review_stage.dart';
import 'package:studymap/features/reviews/services/review_service.dart';

void main() {
  late ReviewService reviewService;

  setUp(() {
    reviewService = ReviewService();
  });

  group('ReviewService', () {
    test('calculates correct review dates for each stage', () {
      final anchor = DateTime(2026, 9, 11, 10, 0);

      expect(
        reviewService.calculateNextReviewDate(anchor, ReviewStage.oneDay),
        DateTime(2026, 9, 12, 10, 0),
      );
      expect(
        reviewService.calculateNextReviewDate(anchor, ReviewStage.threeDays),
        DateTime(2026, 9, 14, 10, 0),
      );
      expect(
        reviewService.calculateNextReviewDate(anchor, ReviewStage.sevenDays),
        DateTime(2026, 9, 18, 10, 0),
      );
      expect(
        reviewService.calculateNextReviewDate(anchor, ReviewStage.thirtyDays),
        DateTime(2026, 10, 11, 10, 0),
      );
      expect(
        reviewService.calculateNextReviewDate(anchor, ReviewStage.sixtyDays),
        DateTime(2026, 11, 10, 10, 0),
      );
      expect(
        reviewService.calculateNextReviewDate(anchor, ReviewStage.ninetyDays),
        DateTime(2026, 12, 10, 10, 0),
      );
    });

    test('anchors next review date to anchorDate when completed on time', () {
      final anchor = DateTime(2026, 9, 1, 9, 0);
      final completed = DateTime(2026, 9, 2, 14, 0);
      final next = reviewService.calculateAnchoredNextReviewDate(
        anchorDate: anchor,
        completedAt: completed,
        nextStage: ReviewStage.threeDays,
      );
      expect(next, DateTime(2026, 9, 4, 9, 0));
    });

    test('bumps overdue anchored review forward to tomorrow local calendar day', () {
      final anchor = DateTime(2026, 9, 1, 9, 0);
      final completedLate = DateTime(2026, 9, 10, 15, 0);
      final next = reviewService.calculateAnchoredNextReviewDate(
        anchorDate: anchor,
        completedAt: completedLate,
        nextStage: ReviewStage.threeDays,
      );
      expect(next, DateTime(2026, 9, 11));
    });

    test('advances stage sequentially and identifies final stage', () {
      expect(reviewService.getNextStage(ReviewStage.oneDay), ReviewStage.threeDays);
      expect(reviewService.getNextStage(ReviewStage.threeDays), ReviewStage.sevenDays);
      expect(reviewService.getNextStage(ReviewStage.sevenDays), ReviewStage.thirtyDays);
      expect(reviewService.getNextStage(ReviewStage.thirtyDays), ReviewStage.sixtyDays);
      expect(reviewService.getNextStage(ReviewStage.sixtyDays), ReviewStage.ninetyDays);
      expect(reviewService.getNextStage(ReviewStage.ninetyDays), ReviewStage.ninetyDays);
      expect(reviewService.isFinalStage(ReviewStage.sixtyDays), isFalse);
      expect(reviewService.isFinalStage(ReviewStage.ninetyDays), isTrue);
    });
  });
}
