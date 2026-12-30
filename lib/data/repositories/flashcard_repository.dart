import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/flashcard_status.dart';
import '../../core/utils/csv_import_utils.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/flashcard.dart' as domain;

final flashcardRepositoryProvider = Provider<FlashcardRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return FlashcardRepository(db);
});

enum FlashcardRating { again, hard, good, easy }

class FlashcardWithContext {
  final domain.Flashcard card;
  final String subjectId;
  final String subjectName;
  final String sectionId;
  final String sectionName;
  final String topicId;
  final String topicName;

  const FlashcardWithContext({
    required this.card,
    required this.subjectId,
    required this.subjectName,
    required this.sectionId,
    required this.sectionName,
    required this.topicId,
    required this.topicName,
  });
}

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
    final now = nowUtc();
    final trimmedHint = hint?.trim();
    final flashcard = domain.Flashcard(
      id: _uuid.v4(),
      topicId: topicId,
      front: front.trim(),
      back: back.trim(),
      hint: (trimmedHint == null || trimmedHint.isEmpty) ? null : trimmedHint,
      status: FlashcardStatus.newCard,
      dueAt: now,
      easeFactor: 2.5,
      intervalDays: 0,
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
          easeFactor: const drift.Value(2.5),
          intervalDays: const drift.Value(0),
          createdAt: flashcard.createdAt,
          updatedAt: flashcard.updatedAt,
        ));

    return flashcard;
  }

  /// Bulk-inserts parsed CSV/TSV flashcards inside a single transaction.
  Future<int> importFlashcardsFromCsv({
    required String topicId,
    required String csvContent,
  }) async {
    final rows = parseFlashcardsCsv(csvContent);
    if (rows.isEmpty) return 0;

    final now = nowUtc();
    await _db.batch((batch) {
      for (final r in rows) {
        batch.insert(
          _db.flashcards,
          FlashcardsCompanion.insert(
            id: _uuid.v4(),
            topicId: topicId,
            front: r.front,
            back: r.back,
            hint: drift.Value(r.hint),
            status: FlashcardStatus.newCard.index,
            dueAt: now,
            easeFactor: const drift.Value(2.5),
            intervalDays: const drift.Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
    return rows.length;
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
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  /// Watches all active (non-archived subject) flashcards with hierarchy names.
  Stream<List<FlashcardWithContext>> watchAllActiveFlashcardsWithContext() {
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

    return query.watch().map((rows) {
      return rows.map((r) {
        final fc = r.readTable(_db.flashcards);
        final top = r.readTable(_db.topics);
        final sec = r.readTable(_db.sections);
        final sub = r.readTable(_db.subjects);
        return FlashcardWithContext(
          card: _mapRowToDomain(fc),
          subjectId: sub.id,
          subjectName: sub.name,
          sectionId: sec.id,
          sectionName: sec.name,
          topicId: top.id,
          topicName: top.name,
        );
      }).toList();
    });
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

  /// Adaptive SM-2 spaced repetition using persisted `easeFactor` and
  /// `intervalDays` with DST-safe local calendar day stepping.
  Future<void> reviewFlashcard(
    domain.Flashcard card,
    FlashcardRating rating, {
    DateTime? nowOverride,
  }) async {
    final now = (nowOverride ?? nowUtc()).toUtc();
    int correct = card.correctCount;
    int incorrect = card.incorrectCount;
    double ease = card.easeFactor.clamp(1.3, 3.5);
    int prevInterval = card.intervalDays < 0 ? 0 : card.intervalDays;
    int nextInterval;
    FlashcardStatus nextStatus;

    switch (rating) {
      case FlashcardRating.again:
        nextInterval = 0;
        ease = (ease - 0.2).clamp(1.3, 3.5);
        nextStatus = FlashcardStatus.learning;
        incorrect += 1;
        break;
      case FlashcardRating.hard:
        nextInterval = prevInterval == 0 ? 1 : (prevInterval * 1.2).ceil();
        ease = (ease - 0.15).clamp(1.3, 3.5);
        nextStatus = nextInterval >= 14
            ? FlashcardStatus.review
            : FlashcardStatus.learning;
        correct += 1;
        break;
      case FlashcardRating.good:
        if (prevInterval == 0) {
          nextInterval = 1;
        } else if (prevInterval == 1) {
          nextInterval = 3;
        } else {
          nextInterval = (prevInterval * ease).round().clamp(prevInterval + 1, 365);
        }
        correct += 1;
        nextStatus = nextInterval >= 14
            ? FlashcardStatus.mastered
            : (correct >= 2 ? FlashcardStatus.review : FlashcardStatus.learning);
        break;
      case FlashcardRating.easy:
        ease = (ease + 0.15).clamp(1.3, 3.5);
        if (prevInterval == 0) {
          nextInterval = 4;
        } else {
          nextInterval =
              (prevInterval * ease * 1.3).round().clamp(prevInterval + 2, 365);
        }
        correct += 1;
        nextStatus = nextInterval >= 10
            ? FlashcardStatus.mastered
            : FlashcardStatus.review;
        break;
    }

    final nextDue = nextInterval == 0
        ? now
        : addCalendarDays(now, nextInterval).toUtc();

    await (_db.update(_db.flashcards)..where((t) => t.id.equals(card.id)))
        .write(
      FlashcardsCompanion(
        status: drift.Value(nextStatus.index),
        dueAt: drift.Value(nextDue),
        reviewCount: drift.Value(card.reviewCount + 1),
        correctCount: drift.Value(correct),
        incorrectCount: drift.Value(incorrect),
        easeFactor: drift.Value(ease),
        intervalDays: drift.Value(nextInterval),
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
      easeFactor: row.easeFactor,
      intervalDays: row.intervalDays,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
