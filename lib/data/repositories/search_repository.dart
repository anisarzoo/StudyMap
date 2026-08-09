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

  SearchRepository(this._db);

  Future<List<SearchResult>> search(String query) async {
    final lowerQuery = '%${query.toLowerCase()}%';

    // Search Subjects
    final subjectQuery = _db.select(_db.subjects)
      ..where((t) => t.name.lower().like(lowerQuery));
    final subjects = await subjectQuery.get();

    // Search Sections (Join with Subject for hierarchy)
    final sectionQuery = _db.select(_db.sections).join([
      innerJoin(_db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])..where(_db.sections.name.lower().like(lowerQuery));
    final sectionsRows = await sectionQuery.get();

    // Search Topics (Join with Section and Subject for hierarchy)
    final topicQuery = _db.select(_db.topics).join([
      innerJoin(_db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      innerJoin(_db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])..where(_db.topics.name.lower().like(lowerQuery));
    final topicsRows = await topicQuery.get();

    // Search Flashcards (Join with Topic, Section, and Subject for hierarchy)
    final flashcardQuery = _db.select(_db.flashcards).join([
      innerJoin(_db.topics, _db.topics.id.equalsExp(_db.flashcards.topicId)),
      innerJoin(_db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      innerJoin(_db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])..where(_db.flashcards.front.lower().like(lowerQuery) | _db.flashcards.back.lower().like(lowerQuery));
    final flashcardsRows = await flashcardQuery.get();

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
      results.add(SearchResult(
        id: topic.id,
        type: SearchResultType.topic,
        title: topic.name,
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

    return results;
  }
}
