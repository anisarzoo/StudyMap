import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/flashcard_status.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/flashcard.dart' as domain;

final flashcardRepositoryProvider = Provider<FlashcardRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return FlashcardRepository(db);
});

enum FlashcardRating { again, hard, good, easy }

class FlashcardRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  FlashcardRepository(this._db);

  Future<domain.Flashcard> createFlashcard({
    required String topicId,
    required String front,
    required String back,
    String? hint,
  }) async {
    final now = DateTime.now();
    final trimmedHint = hint?.trim();
    final flashcard = domain.Flashcard(
      id: _uuid.v4(),
      topicId: topicId,
      front: front.trim(),
      back: back.trim(),
      hint: (trimmedHint == null || trimmedHint.isEmpty) ? null : trimmedHint,
      status: FlashcardStatus.newCard,
      dueAt: now,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.flashcards).insert(FlashcardsCompanion.insert(
          id: flashcard.id,
          topicId: flashcard.topicId,
          front: flashcard.front,
          back: flashcard.back,
          hint: drift.Value(flashcard.hint),
          status: flashcard.status.index,
          dueAt: flashcard.dueAt,
          createdAt: flashcard.createdAt,
          updatedAt: flashcard.updatedAt,
        ));

    return flashcard;
  }

  Future<void> updateFlashcard({
    required String id,
    required String front,
    required String back,
    String? hint,
  }) async {
    final trimmedHint = hint?.trim();
    await (_db.update(_db.flashcards)..where((t) => t.id.equals(id))).write(
      FlashcardsCompanion(
        front: drift.Value(front.trim()),
        back: drift.Value(back.trim()),
        hint: drift.Value(
          (trimmedHint == null || trimmedHint.isEmpty) ? null : trimmedHint,
        ),
        updatedAt: drift.Value(DateTime.now()),
      ),
    );
  }

  /// Watches all active (non-archived subject) flashcards.
  Stream<List<domain.Flashcard>> watchAllActiveFlashcards() {
    final query = _db.select(_db.flashcards).join([
      drift.innerJoin(
          _db.topics, _db.topics.id.equalsExp(_db.flashcards.topicId)),
      drift.innerJoin(
          _db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
      ..where(_db.subjects.isArchived.equals(false))
      ..orderBy([drift.OrderingTerm(expression: _db.flashcards.dueAt)]);

    return query.watch().map(
          (rows) => rows
              .map((r) => _mapRowToDomain(r.readTable(_db.flashcards)))
              .toList(),
        );
  }

  Stream<List<domain.Flashcard>> watchDueFlashcards({DateTime? asOf}) {
    return watchAllActiveFlashcards().map((cards) {
      final cutoff = asOf ?? DateTime.now();
      return cards.where((c) => !c.dueAt.isAfter(cutoff)).toList();
    });
  }

  Stream<int> watchDueFlashcardsCount({DateTime? asOf}) {
    return watchDueFlashcards(asOf: asOf).map((cards) => cards.length);
  }

  Stream<int> watchFlashcardsCountForTopic(String topicId) {
    final countExp = _db.flashcards.id.count();
    final query = _db.selectOnly(_db.flashcards)
      ..addColumns([countExp])
      ..where(_db.flashcards.topicId.equals(topicId));

    return query.watch().map((rows) {
      if (rows.isEmpty) return 0;
      return rows.first.read(countExp) ?? 0;
    });
  }

  Future<int> getFlashcardsCountForTopic(String topicId) async {
    final countExp = _db.flashcards.id.count();
    final query = _db.selectOnly(_db.flashcards)
      ..addColumns([countExp])
      ..where(_db.flashcards.topicId.equals(topicId));

    final rows = await query.get();
    if (rows.isEmpty) return 0;
    return rows.first.read(countExp) ?? 0;
  }

  Stream<List<domain.Flashcard>> watchFlashcardsForTopic(String topicId) {
    return (_db.select(_db.flashcards)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.createdAt, mode: drift.OrderingMode.desc)
          ]))
        .watch()
        .map((rows) => rows.map(_mapRowToDomain).toList());
  }

  Future<void> deleteFlashcard(String id) async {
    await (_db.delete(_db.flashcards)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<domain.Flashcard>> watchFlashcardsByStatus(
      FlashcardStatus status) {
    return watchAllActiveFlashcards()
        .map((cards) => cards.where((c) => c.status == status).toList());
  }

  /// Calculates progressive spaced-repetition intervals using DST-safe local
  /// calendar days. A brand-new card only becomes `mastered` after sustained
  /// recall (`good`/`easy` reaching an interval of 14+ days).
  Future<void> reviewFlashcard(
    domain.Flashcard card,
    FlashcardRating rating, {
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    int correct = card.correctCount;
    int incorrect = card.incorrectCount;
    int intervalDays;
    FlashcardStatus nextStatus;

    const goodLadder = [1, 3, 7, 14, 30, 60, 90];
    const easyLadder = [4, 10, 21, 45, 90, 120];

    switch (rating) {
      case FlashcardRating.again:
        intervalDays = 0;
        nextStatus = FlashcardStatus.learning;
        incorrect += 1;
        break;
      case FlashcardRating.hard:
        intervalDays = 1;
        nextStatus = FlashcardStatus.learning;
        correct += 1;
        break;
      case FlashcardRating.good:
        final step = card.correctCount.clamp(0, goodLadder.length - 1);
        intervalDays = goodLadder[step];
        correct += 1;
        nextStatus = intervalDays >= 14
            ? FlashcardStatus.mastered
            : (correct >= 2
                ? FlashcardStatus.review
                : FlashcardStatus.learning);
        break;
      case FlashcardRating.easy:
        final step = card.correctCount.clamp(0, easyLadder.length - 1);
        intervalDays = easyLadder[step];
        correct += 1;
        nextStatus = intervalDays >= 10
            ? FlashcardStatus.mastered
            : FlashcardStatus.review;
        break;
    }

    final nextDue = intervalDays == 0 ? now : addCalendarDays(now, intervalDays);

    await (_db.update(_db.flashcards)..where((t) => t.id.equals(card.id)))
        .write(
      FlashcardsCompanion(
        status: drift.Value(nextStatus.index),
        dueAt: drift.Value(nextDue),
        reviewCount: drift.Value(card.reviewCount + 1),
        correctCount: drift.Value(correct),
        incorrectCount: drift.Value(incorrect),
        updatedAt: drift.Value(now),
      ),
    );
  }

  domain.Flashcard _mapRowToDomain(Flashcard row) {
    return domain.Flashcard(
      id: row.id,
      topicId: row.topicId,
      front: row.front,
      back: row.back,
      hint: row.hint,
      status: FlashcardStatus.values[row.status],
      dueAt: row.dueAt,
      reviewCount: row.reviewCount,
      correctCount: row.correctCount,
      incorrectCount: row.incorrectCount,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
