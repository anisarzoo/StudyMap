import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/section.dart' as domain;
import '../database/database_provider.dart';

final sectionRepositoryProvider = Provider<SectionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SectionRepository(db);
});

final sectionFutureProvider = FutureProvider.family<domain.Section?, String>((ref, id) {
  return ref.watch(sectionRepositoryProvider).getSection(id);
});

class SectionRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  SectionRepository(this._db);

  Stream<List<domain.Section>> watchSectionsForSubject(String subjectId) {
    return (_db.select(_db.sections)
          ..where((tbl) => tbl.subjectId.equals(subjectId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map((row) => domain.Section(
              id: row.id,
              subjectId: row.subjectId,
              name: row.name,
              sortOrder: row.sortOrder,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
            )).toList());
  }

  Future<List<domain.Section>> getSectionsBySubject(String subjectId) async {
    final rows = await (_db.select(_db.sections)
          ..where((tbl) => tbl.subjectId.equals(subjectId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .get();

    return rows.map((row) => domain.Section(
      id: row.id,
      subjectId: row.subjectId,
      name: row.name,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    )).toList();
  }

  Future<domain.Section> createSection({
    required String subjectId,
    required String name,
    required int sortOrder,
  }) async {
    final now = DateTime.now();
    final section = domain.Section(
      id: _uuid.v4(),
      subjectId: subjectId,
      name: name,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.sections).insert(SectionsCompanion.insert(
          id: section.id,
          subjectId: section.subjectId,
          name: section.name,
          sortOrder: section.sortOrder,
          createdAt: section.createdAt,
          updatedAt: section.updatedAt,
        ));

    return section;
  }

  Future<domain.Section?> getSection(String id) async {
    final row = await (_db.select(_db.sections)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return domain.Section(
      id: row.id,
      subjectId: row.subjectId,
      name: row.name,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<void> deleteSection(String id) async {
    await (_db.delete(_db.sections)..where((t) => t.id.equals(id))).go();
  }

  Future<void> updateSectionOrders(List<domain.Section> orderedSections) async {
    await _db.batch((batch) {
      for (int i = 0; i < orderedSections.length; i++) {
        final section = orderedSections[i].copyWith(sortOrder: i);
        batch.replace(_db.sections, SectionsCompanion.insert(
          id: section.id,
          subjectId: section.subjectId,
          name: section.name,
          sortOrder: section.sortOrder,
          createdAt: section.createdAt,
          updatedAt: section.updatedAt,
        ));
      }
    });
  }
}
