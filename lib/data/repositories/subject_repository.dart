import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/study_material_type.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/subject.dart' as domain;
import 'study_material_repository.dart';

final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final materialRepo = ref.watch(studyMaterialRepositoryProvider);
  return SubjectRepository(db, materialRepo);
});

final subjectFutureProvider =
    StreamProvider.family<domain.Subject?, String>((ref, id) {
  return ref.watch(subjectRepositoryProvider).watchSubject(id);
});

class SubjectDeleteImpact {
  final int sectionCount;
  final int topicCount;
  final int flashcardCount;
  final int materialCount;
  final int sessionCount;

  const SubjectDeleteImpact({
    required this.sectionCount,
    required this.topicCount,
    required this.flashcardCount,
    required this.materialCount,
    required this.sessionCount,
  });
}

class SubjectRepository {
  final AppDatabase _db;
  final StudyMaterialRepository? _materialRepo;
  final _uuid = const Uuid();

  SubjectRepository(this._db, [this._materialRepo]);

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

  Stream<List<domain.Subject>> watchArchivedSubjects() {
    return (_db.select(_db.subjects)
          ..where((t) => t.isArchived.equals(true))
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.updatedAt, mode: drift.OrderingMode.desc)
          ]))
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
    final now = nowUtc();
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
      updatedAt: nowUtc(),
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
    final now = nowUtc();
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
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<void> unarchiveSubject(String id) async {
    await (_db.update(_db.subjects)..where((t) => t.id.equals(id))).write(
      SubjectsCompanion(
        isArchived: const drift.Value(false),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<SubjectDeleteImpact> getDeleteImpact(String subjectId) async {
    final sections = await (_db.select(_db.sections)
          ..where((t) => t.subjectId.equals(subjectId)))
        .get();
    final sectionIds = sections.map((s) => s.id).toList();
    if (sectionIds.isEmpty) {
      return const SubjectDeleteImpact(
        sectionCount: 0,
        topicCount: 0,
        flashcardCount: 0,
        materialCount: 0,
        sessionCount: 0,
      );
    }

    final topics = await (_db.select(_db.topics)
          ..where((t) => t.sectionId.isIn(sectionIds)))
        .get();
    final topicIds = topics.map((t) => t.id).toList();

    final fcExp = _db.flashcards.id.count();
    final fcCount = topicIds.isEmpty
        ? 0
        : ((await (_db.selectOnly(_db.flashcards)
                  ..addColumns([fcExp])
                  ..where(_db.flashcards.topicId.isIn(topicIds)))
                .getSingle())
            .read(fcExp) ??
            0);

    final matExp = _db.studyMaterials.id.count();
    final matCount = topicIds.isEmpty
        ? 0
        : ((await (_db.selectOnly(_db.studyMaterials)
                  ..addColumns([matExp])
                  ..where(_db.studyMaterials.topicId.isIn(topicIds)))
                .getSingle())
            .read(matExp) ??
            0);

    final sessExp = _db.studySessions.id.count();
    final sessCount = (await (_db.selectOnly(_db.studySessions)
              ..addColumns([sessExp])
              ..where(_db.studySessions.subjectId.equals(subjectId)))
            .getSingle())
        .read(sessExp) ??
        0;

    return SubjectDeleteImpact(
      sectionCount: sections.length,
      topicCount: topics.length,
      flashcardCount: fcCount,
      materialCount: matCount,
      sessionCount: sessCount,
    );
  }

  /// Permanently removes a subject, all descendant entities, and local files.
  Future<void> deleteSubjectPermanently(String subjectId) async {
    final localMaterialUris = <String>[];

    await _db.transaction(() async {
      final sections = await (_db.select(_db.sections)
            ..where((t) => t.subjectId.equals(subjectId)))
          .get();
      final sectionIds = sections.map((s) => s.id).toList();

      if (sectionIds.isNotEmpty) {
        final topics = await (_db.select(_db.topics)
              ..where((t) => t.sectionId.isIn(sectionIds)))
            .get();
        final topicIds = topics.map((t) => t.id).toList();

        if (topicIds.isNotEmpty) {
          final materials = await (_db.select(_db.studyMaterials)
                ..where((t) => t.topicId.isIn(topicIds)))
              .get();
          for (final m in materials) {
            if (m.type == StudyMaterialType.localFile.index) {
              localMaterialUris.add(m.uri);
            }
          }

          await (_db.delete(_db.reviewAttempts)
                ..where((t) => t.topicId.isIn(topicIds)))
              .go();
          await (_db.delete(_db.reviewSchedules)
                ..where((t) => t.topicId.isIn(topicIds)))
              .go();
          await (_db.delete(_db.flashcards)
                ..where((t) => t.topicId.isIn(topicIds)))
              .go();
          await (_db.delete(_db.studyMaterials)
                ..where((t) => t.topicId.isIn(topicIds)))
              .go();
          await (_db.delete(_db.studySessions)
                ..where((t) => t.topicId.isIn(topicIds)))
              .go();
          await (_db.delete(_db.topics)..where((t) => t.id.isIn(topicIds)))
              .go();
        }

        await (_db.delete(_db.studySessions)
              ..where((t) => t.sectionId.isIn(sectionIds)))
            .go();
        await (_db.delete(_db.sections)..where((t) => t.id.isIn(sectionIds)))
            .go();
      }

      await (_db.delete(_db.studySessions)
            ..where((t) => t.subjectId.equals(subjectId)))
          .go();
      await (_db.delete(_db.subjects)..where((t) => t.id.equals(subjectId)))
          .go();
    });

    if (localMaterialUris.isNotEmpty && _materialRepo != null) {
      await _materialRepo.deleteLocalFiles(localMaterialUris);
    }
  }
}
