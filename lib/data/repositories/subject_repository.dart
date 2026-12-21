import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/subject.dart' as domain;

final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SubjectRepository(db);
});

final subjectFutureProvider =
    StreamProvider.family<domain.Subject?, String>((ref, id) {
  return ref.watch(subjectRepositoryProvider).watchSubject(id);
});

class SubjectRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  SubjectRepository(this._db);

  domain.Subject _mapRow(Subject row) {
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

  Stream<List<domain.Subject>> watchAllSubjects() {
    return (_db.select(_db.subjects)
          ..where((t) => t.isArchived.equals(false))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  Stream<List<domain.Subject>> watchAllSubjectsIncludingArchived() {
    return (_db.select(_db.subjects)
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  Future<domain.Subject> createSubject({
    required String name,
    required int colorIndex,
    required String iconName,
    int? sortOrder,
  }) async {
    final now = DateTime.now();
    final effectiveSortOrder = sortOrder ?? await _getNextSortOrder();
    final subject = domain.Subject(
      id: _uuid.v4(),
      name: name.trim(),
      colorIndex: colorIndex,
      iconName: iconName,
      sortOrder: effectiveSortOrder,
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

  Future<int> _getNextSortOrder() async {
    final maxExp = _db.subjects.sortOrder.max();
    final query = _db.selectOnly(_db.subjects)..addColumns([maxExp]);
    final row = await query.getSingleOrNull();
    final maxOrder = row?.read(maxExp);
    return maxOrder == null ? 0 : maxOrder + 1;
  }

  Future<void> updateSubject(domain.Subject subject) async {
    final updated = subject.copyWith(
      name: subject.name.trim(),
      updatedAt: DateTime.now(),
    );
    await (_db.update(_db.subjects)..where((t) => t.id.equals(updated.id)))
        .write(
      SubjectsCompanion(
        name: drift.Value(updated.name),
        colorIndex: drift.Value(updated.colorIndex),
        iconName: drift.Value(updated.iconName),
        sortOrder: drift.Value(updated.sortOrder),
        isArchived: drift.Value(updated.isArchived),
        updatedAt: drift.Value(updated.updatedAt),
      ),
    );
  }

  Future<void> updateSubjectOrders(List<domain.Subject> orderedSubjects) async {
    final now = DateTime.now();
    await _db.batch((batch) {
      for (int i = 0; i < orderedSubjects.length; i++) {
        final subject = orderedSubjects[i];
        batch.update(
          _db.subjects,
          SubjectsCompanion(
            sortOrder: drift.Value(i),
            updatedAt: drift.Value(now),
          ),
          where: (t) => t.id.equals(subject.id),
        );
      }
    });
  }

  Stream<domain.Subject?> watchSubject(String id) {
    return (_db.select(_db.subjects)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapRow(row));
  }

  Future<domain.Subject?> getSubject(String id) async {
    final row = await (_db.select(_db.subjects)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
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
