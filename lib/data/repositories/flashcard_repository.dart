import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/flashcard.dart' as domain;
import '../../core/enums/flashcard_status.dart';
import '../database/database_provider.dart';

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
    final flashcard = domain.Flashcard(
      id: _uuid.v4(),
      topicId: topicId,
      front: front,
      back: back,
      hint: hint,
      status: FlashcardStatus.newCard,
      dueAt: now, // Due immediately for new cards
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

  Stream<List<domain.Flashcard>> watchDueFlashcards() {
    final now = DateTime.now();
    return (_db.select(_db.flashcards)
          ..where((t) => t.dueAt.isSmallerOrEqualValue(now)))
        .watch()
        .map(_mapRowsToDomain);
  }

  Stream<int> watchDueFlashcardsCount() {
    final now = DateTime.now();
    final countExp = _db.flashcards.id.count();
    final query = _db.selectOnly(_db.flashcards)
      ..addColumns([countExp])
      ..where(_db.flashcards.dueAt.isSmallerOrEqualValue(now));
      
    return query.watch().map((rows) {
      if (rows.isEmpty) return 0;
      return rows.first.read(countExp) ?? 0;
    });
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
          ..orderBy([(t) => drift.OrderingTerm(expression: t.createdAt, mode: drift.OrderingMode.desc)]))
        .watch()
        .map(_mapRowsToDomain);
  }

  Future<void> deleteFlashcard(String id) async {
    await (_db.delete(_db.flashcards)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<domain.Flashcard>> watchFlashcardsByStatus(FlashcardStatus status) {
    return (_db.select(_db.flashcards)..where((t) => t.status.equals(status.index)))
        .watch()
        .map(_mapRowsToDomain);
  }

  Future<void> reviewFlashcard(domain.Flashcard card, FlashcardRating rating) async {
    final now = DateTime.now();
    DateTime nextDue;
    FlashcardStatus nextStatus;
    int correct = card.correctCount;
    int incorrect = card.incorrectCount;

    // Simple SM-2 like spaced repetition
    switch (rating) {
      case FlashcardRating.again:
        nextDue = now;
        nextStatus = FlashcardStatus.learning;
        incorrect += 1;
        break;
      case FlashcardRating.hard:
        nextDue = now.add(const Duration(days: 1));
        nextStatus = FlashcardStatus.learning;
        correct += 1;
        break;
      case FlashcardRating.good:
        nextDue = now.add(Duration(days: card.reviewCount == 0 ? 3 : 3 * card.reviewCount));
        nextStatus = FlashcardStatus.mastered;
        correct += 1;
        break;
      case FlashcardRating.easy:
        nextDue = now.add(Duration(days: card.reviewCount == 0 ? 7 : 7 * card.reviewCount));
        nextStatus = FlashcardStatus.mastered;
        correct += 1;
        break;
    }

    final updated = card.copyWith(
      status: nextStatus,
      dueAt: nextDue,
      reviewCount: card.reviewCount + 1,
      correctCount: correct,
      incorrectCount: incorrect,
      updatedAt: now,
    );

    await _db.update(_db.flashcards).replace(FlashcardsCompanion.insert(
          id: updated.id,
          topicId: updated.topicId,
          front: updated.front,
          back: updated.back,
          hint: drift.Value(updated.hint),
          status: updated.status.index,
          dueAt: updated.dueAt,
          reviewCount: drift.Value(updated.reviewCount),
          correctCount: drift.Value(updated.correctCount),
          incorrectCount: drift.Value(updated.incorrectCount),
          createdAt: updated.createdAt,
          updatedAt: updated.updatedAt,
        ));
  }

  List<domain.Flashcard> _mapRowsToDomain(List<dynamic> rows) {
    return rows.map((row) => domain.Flashcard(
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
        )).toList();
  }
}
