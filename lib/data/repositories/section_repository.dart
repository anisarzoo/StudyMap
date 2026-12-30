import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/study_material_type.dart';
import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/section.dart' as domain;
import 'study_material_repository.dart';

final sectionRepositoryProvider = Provider<SectionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final materialRepo = ref.watch(studyMaterialRepositoryProvider);
  return SectionRepository(db, materialRepo);
});

final sectionFutureProvider =
    StreamProvider.family<domain.Section?, String>((ref, id) {
  return ref.watch(sectionRepositoryProvider).watchSection(id);
});

class SectionDeleteImpact {
  final int topicCount;
  final int flashcardCount;
  final int materialCount;
  final int sessionCount;

  const SectionDeleteImpact({
    required this.topicCount,
    required this.flashcardCount,
    required this.materialCount,
    required this.sessionCount,
  });
}

class SectionRepository {
  final AppDatabase _db;
  final StudyMaterialRepository? _materialRepo;
  final _uuid = const Uuid();

  SectionRepository(this._db, [this._materialRepo]);

  domain.Section _mapRow(Section row) {
    return domain.Section(
      id: row.id,
      subjectId: row.subjectId,
      name: row.name,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Stream<List<domain.Section>> watchSectionsForSubject(String subjectId) {
    return (_db.select(_db.sections)
          ..where((tbl) => tbl.subjectId.equals(subjectId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  Future<List<domain.Section>> getSectionsBySubject(String subjectId) async {
    final rows = await (_db.select(_db.sections)
          ..where((tbl) => tbl.subjectId.equals(subjectId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .get();
    return rows.map(_mapRow).toList();
  }

  Future<domain.Section> createSection({
    required String subjectId,
    required String name,
    int? sortOrder,
  }) async {
    final now = nowUtc();
    final effectiveSortOrder = sortOrder ?? await _getNextSortOrder(subjectId);
    final section = domain.Section(
      id: _uuid.v4(),
      subjectId: subjectId,
      name: name.trim(),
      sortOrder: effectiveSortOrder,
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

  Future<int> _getNextSortOrder(String subjectId) async {
    final maxExp = _db.sections.sortOrder.max();
    final query = _db.selectOnly(_db.sections)
      ..addColumns([maxExp])
      ..where(_db.sections.subjectId.equals(subjectId));
    final row = await query.getSingleOrNull();
    final maxOrder = row?.read(maxExp);
    return maxOrder == null ? 0 : maxOrder + 1;
  }

  Future<void> updateSection(domain.Section section) async {
    await (_db.update(_db.sections)..where((t) => t.id.equals(section.id)))
        .write(
      SectionsCompanion(
        name: drift.Value(section.name.trim()),
        sortOrder: drift.Value(section.sortOrder),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Stream<domain.Section?> watchSection(String id) {
    return (_db.select(_db.sections)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapRow(row));
  }

  Future<domain.Section?> getSection(String id) async {
    final row = await (_db.select(_db.sections)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  Future<SectionDeleteImpact> getDeleteImpact(String sectionId) async {
    final topics = await (_db.select(_db.topics)
          ..where((t) => t.sectionId.equals(sectionId)))
        .get();
    final topicIds = topics.map((t) => t.id).toList();
    if (topicIds.isEmpty) {
      return const SectionDeleteImpact(
        topicCount: 0,
        flashcardCount: 0,
        materialCount: 0,
        sessionCount: 0,
      );
    }

    final flashcardCountExp = _db.flashcards.id.count();
    final flashcardsRow = await (_db.selectOnly(_db.flashcards)
          ..addColumns([flashcardCountExp])
          ..where(_db.flashcards.topicId.isIn(topicIds)))
        .getSingle();

    final materialCountExp = _db.studyMaterials.id.count();
    final materialsRow = await (_db.selectOnly(_db.studyMaterials)
          ..addColumns([materialCountExp])
          ..where(_db.studyMaterials.topicId.isIn(topicIds)))
        .getSingle();

    final sessionCountExp = _db.studySessions.id.count();
    final sessionsRow = await (_db.selectOnly(_db.studySessions)
          ..addColumns([sessionCountExp])
          ..where(_db.studySessions.sectionId.equals(sectionId) |
              _db.studySessions.topicId.isIn(topicIds)))
        .getSingle();

    return SectionDeleteImpact(
      topicCount: topics.length,
      flashcardCount: flashcardsRow.read(flashcardCountExp) ?? 0,
      materialCount: materialsRow.read(materialCountExp) ?? 0,
      sessionCount: sessionsRow.read(sessionCountExp) ?? 0,
    );
  }

  /// Explicitly deletes all child rows inside a transaction (safe on both
  /// fresh v5 and upgraded v4 schemas), then removes copied local files.
  Future<void> deleteSection(String id) async {
    final localMaterialUris = <String>[];

    await _db.transaction(() async {
      final topics = await (_db.select(_db.topics)
            ..where((t) => t.sectionId.equals(id)))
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
        await (_db.delete(_db.topics)..where((t) => t.id.isIn(topicIds))).go();
      }

      await (_db.delete(_db.studySessions)
            ..where((t) => t.sectionId.equals(id)))
          .go();
      await (_db.delete(_db.sections)..where((t) => t.id.equals(id))).go();
    });

    if (localMaterialUris.isNotEmpty && _materialRepo != null) {
      await _materialRepo.deleteLocalFiles(localMaterialUris);
    }
  }

  Future<void> updateSectionOrders(List<domain.Section> orderedSections) async {
    final now = nowUtc();
    await _db.batch((batch) {
      for (int i = 0; i < orderedSections.length; i++) {
        final section = orderedSections[i];
        batch.update(
          _db.sections,
          SectionsCompanion(
            sortOrder: drift.Value(i),
            updatedAt: drift.Value(now),
          ),
          where: (t) => t.id.equals(section.id),
        );
      }
    });
  }
}
