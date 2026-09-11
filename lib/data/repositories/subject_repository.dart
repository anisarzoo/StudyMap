import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/subject.dart' as domain;
import '../database/database_provider.dart';

final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SubjectRepository(db);
});

final subjectFutureProvider = FutureProvider.family<domain.Subject?, String>((ref, id) {
  return ref.watch(subjectRepositoryProvider).watchSubject(id).first;
});

class SubjectRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  SubjectRepository(this._db);

  Stream<List<domain.Subject>> watchAllSubjects() {
    return (_db.select(_db.subjects)
          ..where((t) => t.isArchived.equals(false))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map((row) => domain.Subject(
              id: row.id,
              name: row.name,
              colorIndex: row.colorIndex,
              iconName: row.iconName,
              sortOrder: row.sortOrder,
              isArchived: row.isArchived,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
            )).toList());
  }

  Future<domain.Subject> createSubject({
    required String name,
    required int colorIndex,
    required String iconName,
    required int sortOrder,
  }) async {
    final now = DateTime.now();
    final subject = domain.Subject(
      id: _uuid.v4(),
      name: name,
      colorIndex: colorIndex,
      iconName: iconName,
      sortOrder: sortOrder,
      isArchived: false,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.subjects).insert(SubjectsCompanion.insert(
          id: subject.id,
          name: subject.name,
          colorIndex: subject.colorIndex,
          iconName: subject.iconName,
          sortOrder: subject.sortOrder,
          isArchived: const drift.Value(false),
          createdAt: subject.createdAt,
          updatedAt: subject.updatedAt,
        ));

    return subject;
  }

  Future<void> updateSubject(domain.Subject subject) async {
    final updated = subject.copyWith(updatedAt: DateTime.now());
    await _db.update(_db.subjects).replace(SubjectsCompanion.insert(
          id: updated.id,
          name: updated.name,
          colorIndex: updated.colorIndex,
          iconName: updated.iconName,
          sortOrder: updated.sortOrder,
          isArchived: drift.Value(updated.isArchived),
          createdAt: updated.createdAt,
          updatedAt: updated.updatedAt,
        ));
  }

  Future<void> updateSubjectOrders(List<domain.Subject> orderedSubjects) async {
    await _db.batch((batch) {
      for (int i = 0; i < orderedSubjects.length; i++) {
        final subject = orderedSubjects[i].copyWith(sortOrder: i);
        batch.replace(_db.subjects, SubjectsCompanion.insert(
          id: subject.id,
          name: subject.name,
          colorIndex: subject.colorIndex,
          iconName: subject.iconName,
          sortOrder: subject.sortOrder,
          isArchived: drift.Value(subject.isArchived),
          createdAt: subject.createdAt,
          updatedAt: subject.updatedAt,
        ));
      }
    });
  }

  Stream<domain.Subject?> watchSubject(String id) {
    return (_db.select(_db.subjects)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null
            ? null
            : domain.Subject(
                id: row.id,
                name: row.name,
                colorIndex: row.colorIndex,
                iconName: row.iconName,
                sortOrder: row.sortOrder,
                isArchived: row.isArchived,
                createdAt: row.createdAt,
                updatedAt: row.updatedAt,
              ));
  }

  Future<domain.Subject?> getSubject(String id) async {
    final row = await (_db.select(_db.subjects)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return domain.Subject(
      id: row.id,
      name: row.name,
      colorIndex: row.colorIndex,
      iconName: row.iconName,
      sortOrder: row.sortOrder,
      isArchived: row.isArchived,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<void> archiveSubject(String id) async {
    await (_db.update(_db.subjects)..where((t) => t.id.equals(id))).write(
      SubjectsCompanion(
        isArchived: const drift.Value(true),
        updatedAt: drift.Value(DateTime.now()),
      ),
    );
  }
}
