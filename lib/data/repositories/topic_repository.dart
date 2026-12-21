import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/study_material_type.dart';
import '../../core/enums/topic_status.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/topic.dart' as domain;
import 'study_material_repository.dart';

final topicRepositoryProvider = Provider<TopicRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final materialRepo = ref.watch(studyMaterialRepositoryProvider);
  return TopicRepository(db, materialRepo);
});

final topicFutureProvider =
    StreamProvider.family<domain.Topic?, String>((ref, id) {
  return ref.watch(topicRepositoryProvider).watchTopic(id);
});

class TopicDeleteImpact {
  final int flashcardCount;
  final int materialCount;
  final int sessionCount;

  const TopicDeleteImpact({
    required this.flashcardCount,
    required this.materialCount,
    required this.sessionCount,
  });
}

class TopicRepository {
  final AppDatabase _db;
  final StudyMaterialRepository? _materialRepo;
  final _uuid = const Uuid();

  TopicRepository(this._db, [this._materialRepo]);

  domain.Topic _mapRow(Topic row) {
    return domain.Topic(
      id: row.id,
      sectionId: row.sectionId,
      name: row.name,
      status: TopicStatus.values[row.status],
      notes: row.notes,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Stream<List<domain.Topic>> watchTopicsForSection(String sectionId) {
    return (_db.select(_db.topics)
          ..where((tbl) => tbl.sectionId.equals(sectionId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  Future<List<domain.Topic>> getTopicsBySection(String sectionId) async {
    final rows = await (_db.select(_db.topics)
          ..where((tbl) => tbl.sectionId.equals(sectionId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .get();
    return rows.map(_mapRow).toList();
  }

  Future<domain.Topic> createTopic({
    required String sectionId,
    required String name,
    int? sortOrder,
  }) async {
    final now = DateTime.now();
    final effectiveSortOrder = sortOrder ?? await _getNextSortOrder(sectionId);
    final topic = domain.Topic(
      id: _uuid.v4(),
      sectionId: sectionId,
      name: name.trim(),
      status: TopicStatus.notStarted,
      sortOrder: effectiveSortOrder,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.topics).insert(TopicsCompanion.insert(
          id: topic.id,
          sectionId: topic.sectionId,
          name: topic.name,
          status: topic.status.index,
          notes: drift.Value(topic.notes),
          sortOrder: topic.sortOrder,
          createdAt: topic.createdAt,
          updatedAt: topic.updatedAt,
        ));

    return topic;
  }

  Future<int> _getNextSortOrder(String sectionId) async {
    final maxExp = _db.topics.sortOrder.max();
    final query = _db.selectOnly(_db.topics)
      ..addColumns([maxExp])
      ..where(_db.topics.sectionId.equals(sectionId));
    final row = await query.getSingleOrNull();
    final maxOrder = row?.read(maxExp);
    return maxOrder == null ? 0 : maxOrder + 1;
  }

  Stream<domain.Topic?> watchTopic(String id) {
    return (_db.select(_db.topics)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapRow(row));
  }

  Future<domain.Topic?> getTopic(String id) async {
    final row = await (_db.select(_db.topics)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  Future<List<domain.Topic>> getInProgressTopics() async {
    final query = _db.select(_db.topics).join([
      drift.innerJoin(
          _db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
      ..where(_db.topics.status.equals(TopicStatus.inProgress.index) &
          _db.subjects.isArchived.equals(false))
      ..orderBy([
        drift.OrderingTerm(
            expression: _db.topics.updatedAt, mode: drift.OrderingMode.desc)
      ]);
    final rows = await query.get();
    return rows.map((r) => _mapRow(r.readTable(_db.topics))).toList();
  }

  Stream<List<domain.Topic>> watchInProgressTopics() {
    final query = _db.select(_db.topics).join([
      drift.innerJoin(
          _db.sections, _db.sections.id.equalsExp(_db.topics.sectionId)),
      drift.innerJoin(
          _db.subjects, _db.subjects.id.equalsExp(_db.sections.subjectId)),
    ])
      ..where(_db.topics.status.equals(TopicStatus.inProgress.index) &
          _db.subjects.isArchived.equals(false))
      ..orderBy([
        drift.OrderingTerm(
            expression: _db.topics.updatedAt, mode: drift.OrderingMode.desc)
      ]);
    return query
        .watch()
        .map((rows) => rows.map((r) => _mapRow(r.readTable(_db.topics))).toList());
  }

  Future<void> updateTopic(domain.Topic topic) async {
    final now = DateTime.now();
    await (_db.update(_db.topics)..where((t) => t.id.equals(topic.id))).write(
      TopicsCompanion(
        name: drift.Value(topic.name.trim()),
        status: drift.Value(topic.status.index),
        notes: drift.Value(topic.notes),
        sortOrder: drift.Value(topic.sortOrder),
        updatedAt: drift.Value(now),
      ),
    );
  }

  Future<TopicDeleteImpact> getDeleteImpact(String topicId) async {
    final fcExp = _db.flashcards.id.count();
    final fcRow = await (_db.selectOnly(_db.flashcards)
          ..addColumns([fcExp])
          ..where(_db.flashcards.topicId.equals(topicId)))
        .getSingle();

    final matExp = _db.studyMaterials.id.count();
    final matRow = await (_db.selectOnly(_db.studyMaterials)
          ..addColumns([matExp])
          ..where(_db.studyMaterials.topicId.equals(topicId)))
        .getSingle();

    final sessExp = _db.studySessions.id.count();
    final sessRow = await (_db.selectOnly(_db.studySessions)
          ..addColumns([sessExp])
          ..where(_db.studySessions.topicId.equals(topicId)))
        .getSingle();

    return TopicDeleteImpact(
      flashcardCount: fcRow.read(fcExp) ?? 0,
      materialCount: matRow.read(matExp) ?? 0,
      sessionCount: sessRow.read(sessExp) ?? 0,
    );
  }

  Future<void> deleteTopic(String id) async {
    final localMaterialUris = <String>[];

    await _db.transaction(() async {
      final materials = await (_db.select(_db.studyMaterials)
            ..where((t) => t.topicId.equals(id)))
          .get();
      for (final m in materials) {
        if (m.type == StudyMaterialType.localFile.index) {
          localMaterialUris.add(m.uri);
        }
      }

      await (_db.delete(_db.reviewAttempts)..where((t) => t.topicId.equals(id)))
          .go();
      await (_db.delete(_db.reviewSchedules)
            ..where((t) => t.topicId.equals(id)))
          .go();
      await (_db.delete(_db.flashcards)..where((t) => t.topicId.equals(id)))
          .go();
      await (_db.delete(_db.studyMaterials)..where((t) => t.topicId.equals(id)))
          .go();
      await (_db.delete(_db.studySessions)..where((t) => t.topicId.equals(id)))
          .go();
      await (_db.delete(_db.topics)..where((t) => t.id.equals(id))).go();
    });

    if (localMaterialUris.isNotEmpty && _materialRepo != null) {
      await _materialRepo.deleteLocalFiles(localMaterialUris);
    }
  }

  Future<void> updateTopicOrders(List<domain.Topic> orderedTopics) async {
    final now = DateTime.now();
    await _db.batch((batch) {
      for (int i = 0; i < orderedTopics.length; i++) {
        final topic = orderedTopics[i];
        batch.update(
          _db.topics,
          TopicsCompanion(
            sortOrder: drift.Value(i),
            updatedAt: drift.Value(now),
          ),
          where: (t) => t.id.equals(topic.id),
        );
      }
    });
  }
}
