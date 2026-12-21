import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/search_result.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepository(ref.watch(databaseProvider));
});

class SearchRepository {
  final AppDatabase _db;
  static const int _maxPerCategory = 25;

  SearchRepository(this._db);

  String _escapeLikePattern(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  Future<List<SearchResult>> search(String rawQuery) async {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return const [];

    final escaped = _escapeLikePattern(trimmed.toLowerCase());
    final pattern = '%$escaped%';

    // Subjects (non-archived only)
    final subjects = await (_db.select(_db.subjects)
          ..where((t) =>
              t.isArchived.equals(false) &
              t.name.lower().like(pattern, escapeChar: r'\'))
          ..limit(_maxPerCategory))
        .get();

    // Sections
    final sectionsRows = await (_db.select(_db.sections).join([
      innerJoin(_db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
          ..where(_db.subjects.isArchived.equals(false) &
              _db.sections.name.lower().like(pattern, escapeChar: r'\'))
          ..limit(_maxPerCategory))
        .get();

    // Topics (matching name OR notes)
    final topicsRows = await (_db.select(_db.topics).join([
      innerJoin(_db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      innerJoin(_db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
          ..where(_db.subjects.isArchived.equals(false) &
              (_db.topics.name.lower().like(pattern, escapeChar: r'\') |
                  _db.topics.notes.lower().like(pattern, escapeChar: r'\')))
          ..limit(_maxPerCategory))
        .get();

    // Flashcards
    final flashcardsRows = await (_db.select(_db.flashcards).join([
      innerJoin(_db.topics, _db.topics.id.equalsExp(_db.flashcards.topicId)),
      innerJoin(_db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      innerJoin(_db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
          ..where(_db.subjects.isArchived.equals(false) &
              (_db.flashcards.front.lower().like(pattern, escapeChar: r'\') |
                  _db.flashcards.back.lower().like(pattern, escapeChar: r'\')))
          ..limit(_maxPerCategory))
        .get();

    final results = <SearchResult>[];

    for (final s in subjects) {
      results.add(SearchResult(
        id: s.id,
        type: SearchResultType.subject,
        title: s.name,
        hierarchyPath: s.name,
        parentId: s.id,
      ));
    }

    for (final row in sectionsRows) {
      final section = row.readTable(_db.sections);
      final subject = row.readTable(_db.subjects);
      results.add(SearchResult(
        id: section.id,
        type: SearchResultType.section,
        title: section.name,
        hierarchyPath: '${subject.name} → ${section.name}',
        parentId: subject.id,
      ));
    }

    for (final row in topicsRows) {
      final topic = row.readTable(_db.topics);
      final section = row.readTable(_db.sections);
      final subject = row.readTable(_db.subjects);
      final matchedNotes = topic.notes != null &&
          topic.notes!.toLowerCase().contains(trimmed.toLowerCase()) &&
          !topic.name.toLowerCase().contains(trimmed.toLowerCase());
      results.add(SearchResult(
        id: topic.id,
        type: SearchResultType.topic,
        title: topic.name,
        subtitle: matchedNotes ? 'Matched in notes' : null,
        hierarchyPath: '${subject.name} → ${section.name} → ${topic.name}',
        parentId: section.id,
      ));
    }

    for (final row in flashcardsRows) {
      final flashcard = row.readTable(_db.flashcards);
      final topic = row.readTable(_db.topics);
      final section = row.readTable(_db.sections);
      final subject = row.readTable(_db.subjects);
      results.add(SearchResult(
        id: flashcard.id,
        type: SearchResultType.flashcard,
        title: flashcard.front,
        subtitle: flashcard.back,
        hierarchyPath: '${subject.name} → ${section.name} → ${topic.name}',
        parentId: topic.id,
      ));
    }

    // Keep reference helper avoided: remove unused dummy method below.
    return results;
  }
}
