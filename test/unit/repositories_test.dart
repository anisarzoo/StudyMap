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
import 'package:studymap/data/repositories/study_material_repository.dart';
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
  late StudyMaterialRepository materialRepo;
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
    materialRepo = StudyMaterialRepository(db);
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

    final start = DateTime.utc(2026, 6, 1, 10, 0, 0);
    final pausedAt = DateTime.utc(2026, 6, 1, 10, 20, 0);
    final end = DateTime.utc(2026, 6, 1, 10, 30, 0);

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

    final now = DateTime.utc(2026, 9, 1, 9, 0);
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
    final attempts = await reviewRepo.watchAttemptsForTopic(topic.id).first;
    expect(attempts.length, 1);
    expect(attempts.first.durationSeconds, 300);
  });

  test('ReviewSchedule supports pause, resume, reschedule, and reset', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Economics',
      colorIndex: 3,
      iconName: 'show_chart',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Micro',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Elasticity',
    );

    final now = DateTime.utc(2026, 7, 1, 10, 0);
    await reviewRepo.createOrUpdateSchedule(
      topicId: topic.id,
      nextReviewDate: now,
      anchorDate: now,
    );
    final schedule = (await reviewRepo.getScheduleForTopic(topic.id))!;

    await reviewRepo.pauseSchedule(schedule.id);
    expect(
      (await reviewRepo.getScheduleForTopic(topic.id))?.status,
      ReviewStatus.paused,
    );
    // Completing a study session must keep paused schedules paused.
    await reviewRepo.createOrUpdateSchedule(
      topicId: topic.id,
      nextReviewDate: now.add(const Duration(days: 5)),
      anchorDate: now,
    );
    expect(
      (await reviewRepo.getScheduleForTopic(topic.id))?.status,
      ReviewStatus.paused,
    );

    await reviewRepo.resumeSchedule(schedule.id);
    expect(
      (await reviewRepo.getScheduleForTopic(topic.id))?.status,
      ReviewStatus.scheduled,
    );

    final targetDate = DateTime(2026, 7, 15);
    await reviewRepo.rescheduleTo(schedule.id, targetDate);
    final rescheduled = (await reviewRepo.getScheduleForTopic(topic.id))!;
    expect(rescheduled.nextReviewDate.toLocal().day, 15);
    expect(rescheduled.nextReviewDate.toLocal().month, 7);

    await reviewRepo.resetSchedule(schedule.id);
    final reset = (await reviewRepo.getScheduleForTopic(topic.id))!;
    expect(reset.currentStage, ReviewStage.oneDay);
    expect(reset.completedStages, isEmpty);
    expect(reset.status, ReviewStatus.scheduled);
  });

  test('flashcards use adaptive SM-2 intervals and exclude archived subjects', () async {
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
    final t0 = DateTime.utc(2026, 6, 1, 12, 0);

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.status, FlashcardStatus.learning);
    expect(card.intervalDays, 1);
    expect(card.easeFactor, 2.5);

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.status, FlashcardStatus.review);
    expect(card.intervalDays, 3);

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.intervalDays, 8); // round(3 * 2.5) = 8

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.good, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.status, FlashcardStatus.mastered);
    expect(card.intervalDays, 20); // round(8 * 2.5) = 20

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.again, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.intervalDays, 0);
    expect(card.easeFactor, closeTo(2.3, 0.001));
    expect(card.status, FlashcardStatus.learning);

    await flashcardRepo.reviewFlashcard(card, FlashcardRating.easy, nowOverride: t0);
    card = (await flashcardRepo.watchFlashcardsForTopic(topic.id).first).first;
    expect(card.intervalDays, 4);
    expect(card.easeFactor, closeTo(2.45, 0.001));

    await subjectRepo.archiveSubject(subject.id);
    final activeCards = await flashcardRepo.watchAllActiveFlashcards().first;
    expect(activeCards, isEmpty);
  });

  test('CSV batch import inserts valid cards into topic', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Latin',
      colorIndex: 4,
      iconName: 'translate',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Vocab',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Verbs',
    );

    final count = await flashcardRepo.importFlashcardsFromCsv(
      topicId: topic.id,
      csvContent: 'front,back,hint\namo,I love,1st conj\nvideo,I see,',
    );
    expect(count, 2);
    final cards = await flashcardRepo.watchFlashcardsForTopic(topic.id).first;
    expect(cards.length, 2);
    expect(cards.any((c) => c.hint == '1st conj'), isTrue);
  });

  test('subtopics support nesting, dynamic indexing, and recursive deletion', () async {
    final subject = await subjectRepo.createSubject(
      name: 'Physics',
      colorIndex: 0,
      iconName: 'science',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Mechanics',
    );
    final parent = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'Kinematics',
    );
    final child = await topicRepo.createTopic(
      sectionId: section.id,
      parentTopicId: parent.id,
      name: 'Equations of Motion',
    );
    await flashcardRepo.createFlashcard(
      topicId: child.id,
      front: 'v = ?',
      back: 'u + at',
    );

    final topLevel = await topicRepo.watchTopicsForSection(section.id).first;
    expect(topLevel.length, 1);
    expect(topLevel.first.id, parent.id);

    final children = await topicRepo.watchSubtopics(parent.id).first;
    expect(children.length, 1);
    expect(children.first.id, child.id);

    final ancestors = await topicRepo.getTopicAncestors(child.id);
    expect(ancestors.map((t) => t.name).toList(), [
      'Kinematics',
      'Equations of Motion',
    ]);
    expect(await topicRepo.computeDisplayIndex(child), '01.01.01');

    final impact = await topicRepo.getDeleteImpact(parent.id);
    expect(impact.subtopicCount, 1);
    expect(impact.flashcardCount, 1);

    await topicRepo.deleteTopic(parent.id);
    expect(await db.select(db.topics).get(), isEmpty);
    expect(await db.select(db.flashcards).get(), isEmpty);
  });

  test('StudyMaterials persists lastPage bookmark', () async {
    final subject = await subjectRepo.createSubject(
      name: 'CS',
      colorIndex: 0,
      iconName: 'computer',
    );
    final section = await sectionRepo.createSection(
      subjectId: subject.id,
      name: 'Systems',
    );
    final topic = await topicRepo.createTopic(
      sectionId: section.id,
      name: 'OS',
    );
    final link = await materialRepo.addWebLink(
      topicId: topic.id,
      title: 'Textbook',
      url: 'https://example.com/os',
    );

    await materialRepo.updateLastPage(link.id, 42);
    final list = await materialRepo.getMaterialsForTopic(topic.id);
    expect(list.first.lastPage, 42);

    await materialRepo.updateLastPage(link.id, null);
    final cleared = await materialRepo.getMaterialsForTopic(topic.id);
    expect(cleared.first.lastPage, isNull);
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
