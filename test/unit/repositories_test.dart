import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studymap/core/enums/flashcard_status.dart';
import 'package:studymap/core/enums/review_stage.dart';
import 'package:studymap/core/enums/review_status.dart';
import 'package:studymap/core/enums/study_activity_type.dart';
import 'package:studymap/core/enums/study_session_status.dart';
import 'package:studymap/data/database/app_database.dart';
import 'package:studymap/data/models/study_session.dart' show StudySessionX;
import 'package:studymap/data/repositories/daily_summary_repository.dart';
import 'package:studymap/data/repositories/flashcard_repository.dart';
import 'package:studymap/data/repositories/review_schedule_repository.dart';
import 'package:studymap/data/repositories/search_repository.dart';
import 'package:studymap/data/repositories/section_repository.dart';
import 'package:studymap/data/repositories/study_session_repository.dart';
import 'package:studymap/data/repositories/subject_repository.dart';
import 'package:studymap/data/repositories/topic_repository.dart';
import 'package:studymap/features/reviews/services/review_service.dart';

void main() {
  late AppDatabase db;
  late SubjectRepository subjectRepo;
  late SectionRepository sectionRepo;
  late TopicRepository topicRepo;
  late FlashcardRepository flashcardRepo;
  late ReviewScheduleRepository reviewRepo;
  late ReviewService reviewService;
  late StudySessionRepository sessionRepo;
  late DailySummaryRepository summaryRepo;
  late SearchRepository searchRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    subjectRepo = SubjectRepository(db);
    sectionRepo = SectionRepository(db);
    topicRepo = TopicRepository(db);
    flashcardRepo = FlashcardRepository(db);
    reviewRepo = ReviewScheduleRepository(db);
    reviewService = ReviewService();
    sessionRepo = StudySessionRepository(db, reviewRepo, reviewService);
    summaryRepo = DailySummaryRepository(db);
    searchRepo = SearchRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('persists targetDurationSeconds and cancels stray active sessions', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Physics',
      colorIndex: 0,
      iconName: 'science',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Mechanics',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Kinematics',
    );

    final first = await sessionRepo.createSession(
      subjectId: subject.id,
      sectionId: section.id,
      topicId: topic.id,
      activityType: StudyActivityType.reading,
      targetDurationSeconds: 1500,
    );
    final loadedFirst = await sessionRepo.getActiveSession();
    expect(loadedFirst?.id, first.id);
    expect(loadedFirst?.targetDurationSeconds, 1500);

    final second = await sessionRepo.createSession(
      subjectId: subject.id,
      sectionId: section.id,
      topicId: topic.id,
      activityType: StudyActivityType.problemSolving,
      targetDurationSeconds: 2700,
    );
    final active = await sessionRepo.getActiveSession();
    expect(active?.id, second.id);
    expect(active?.targetDurationSeconds, 2700);
  });

  test('completeSession excludes paused time and derives DailyStudySummary accurately', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Math',
      colorIndex: 1,
      iconName: 'calculate',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Calculus',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Derivatives',
    );

    final start = DateTime(2026, 6, 1, 10, 0, 0);
    final pausedAt = DateTime(2026, 6, 1, 10, 20, 0);
    final end = DateTime(2026, 6, 1, 10, 30, 0);

    final session = await sessionRepo.createSession(
      subjectId: subject.id,
      sectionId: section.id,
      topicId: topic.id,
      activityType: StudyActivityType.reading,
    );
    final paused = session.copyWith(
      startedAt: start,
      status: StudySessionStatus.paused,
      pausedAt: pausedAt,
      totalPausedDurationSeconds: 120,
    );
    await db.update(db.studySessions).replace(StudySessionsCompanion.insert(
          id: paused.id,
          subjectId: paused.subjectId,
          sectionId: paused.sectionId,
          topicId: paused.topicId,
          activityType: paused.activityType.index,
          status: paused.status.index,
          startedAt: paused.startedAt,
          pausedAt: Value(paused.pausedAt),
          totalPausedDurationSeconds: Value(paused.totalPausedDurationSeconds),
          createdAt: paused.createdAt,
        ));

    final completed = await sessionRepo.completeSession(
      paused,
      endedAtOverride: end,
    );
    // 30m (1800s) - 2m prior pause (120s) - 10m ongoing pause (600s) = 1080s
    expect(completed.totalPausedDurationSeconds, 720);
    expect(completed.effectiveDurationSeconds(), 1080);

    final summary = await summaryRepo.watchSummary(end).first;
    expect(summary, isNotNull);
    expect(summary!.totalStudySeconds, 1080);
    expect(summary.sessionsCompleted, 1);
    expect(summary.topicsStudied, 1);
  });

  test('completing final 90-day review records ReviewAttempt and marks completed', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Bio',
      colorIndex: 2,
      iconName: 'science',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Cells',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Mitosis',
    );

    final now = DateTime(2026, 9, 1, 9, 0);
    await reviewRepo.createOrUpdateSchedule(
      topicId: topic.id,
      nextReviewDate: now,
      anchorDate: now.subtract(const Duration(days: 90)),
    );
    final schedule = (await reviewRepo.getScheduleForTopic(topic.id))!;

    await reviewRepo.completeReview(
      schedule: schedule.copyWith(currentStage: ReviewStage.ninetyDays),
      completedAt: now,
      durationSeconds: 300,
      nextStage: ReviewStage.ninetyDays,
      nextReviewDate: now,
      markCompleted: true,
    );

    final updated = await reviewRepo.getScheduleForTopic(topic.id);
    expect(updated?.status, ReviewStatus.completed);
    final attempts = await db.select(db.reviewAttempts).get();
    expect(attempts.length, 1);
    expect(attempts.first.durationSeconds, 300);
  });

  test('flashcards progress monotonically and exclude archived subjects', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Chem',
      colorIndex: 3,
      iconName: 'science',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Atoms',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Orbitals',
    );

    var card = await flashcardRepo.createFlashcard(
      topicId: topic.id,
      front: 'Q',
      back: 'A',
    );
    final t0 = DateTime(2026, 6, 1, 12, 0);

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.status, FlashcardStatus.learning);
    expect(card.dueAt, DateTime(2026, 6, 2, 12, 0)); // 1 day

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.status, FlashcardStatus.review);
    expect(card.dueAt, DateTime(2026, 6, 4, 12, 0)); // 3 days

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.dueAt, DateTime(2026, 6, 8, 12, 0)); // 7 days

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.status, FlashcardStatus.mastered);
    expect(card.dueAt, DateTime(2026, 6, 15, 12, 0)); // 14 days

    await subjectRepo.archiveSubject(subject.id);
    final activeCards = await flashcardRepo.watchAllActiveFlashcards().first;
    expect(activeCards, isEmpty);
  });

  test('search escapes LIKE wildcards, searches notes, and excludes archived subjects', () async {
    final active = await subjectRepo.createSubject(
      name: 'Algorithms',
      colorIndex: 0,
      iconName: 'computer',
    );
    final sec = await sectionRepo.createSection(
      subjectId: active.id,
      name: 'Graphs',
    );
    final topic = await topicRepo.createTopic(
      sectionId: sec.id,
      name: '100% Optimal Paths',
    );
    await topicRepo.updateTopic(topic.copyWith(notes: 'Dijkstra uses a priority queue'));

    final archived = await subjectRepo.createSubject(
      name: 'Old Subject',
      colorIndex: 1,
      iconName: 'book',
    );
    await subjectRepo.archiveSubject(archived.id);

    final pctResults = await searchRepo.search('100%');
    expect(pctResults.any((r) => r.title == '100% Optimal Paths'), isTrue);

    final wildResults = await searchRepo.search('%');
    expect(wildResults.length, 1);

    final noteResults = await searchRepo.search('dijkstra');
    expect(noteResults.any((r) => r.id == topic.id), isTrue);

    final archivedResults = await searchRepo.search('Old');
    expect(archivedResults, isEmpty);
  });

  test('deleting a section cascades all child records cleanly', () async {
    final subject = await subjectRepo.createSubject(
      name: 'History',
      colorIndex: 4,
      iconName: 'history_edu',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Modern',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Industrial Revolution',
    );
    await flashcardRepo.createFlashcard(
      topicId: topic.id,
      front: 'When?',
      back: '18th-19th c.',
    );
    await sessionRepo.createSession(
      subjectId: subject.id,
      sectionId: section.id,
      topicId: topic.id,
      activityType: StudyActivityType.reading,
    );

    final impact = await sectionRepo.getDeleteImpact(section.id);
    expect(impact.topicCount, 1);
    expect(impact.flashcardCount, 1);
    expect(impact.sessionCount, 1);

    await sectionRepo.deleteSection(section.id);
    expect(await db.select(db.topics).get(), isEmpty);
    expect(await db.select(db.flashcards).get(), isEmpty);
    expect(await db.select(db.studySessions).get(), isEmpty);
  });
}
