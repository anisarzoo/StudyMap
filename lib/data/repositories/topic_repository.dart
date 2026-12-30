import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/enums/study_material_type.dart';
import '../../core/enums/topic_status.dart';
import '../../core/utils/date_utils.dart';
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

final subtopicsProvider =
    StreamProvider.family<List<domain.Topic>, String>((ref, parentTopicId) {
  return ref.watch(topicRepositoryProvider).watchSubtopics(parentTopicId);
});

class TopicDeleteImpact {
  final int subtopicCount;
  final int flashcardCount;
  final int materialCount;
  final int sessionCount;

  const TopicDeleteImpact({
    required this.subtopicCount,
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
      parentTopicId: row.parentTopicId,
      name: row.name,
      status: TopicStatus.values[row.status],
      notes: row.notes,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  /// Watches top-level topics for [sectionId] (excludes nested subtopics).
  Stream<List<domain.Topic>> watchTopicsForSection(String sectionId) {
    return (_db.select(_db.topics)
          ..where((tbl) =>
              tbl.sectionId.equals(sectionId) & tbl.parentTopicId.isNull())
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  Future<List<domain.Topic>> getTopicsBySection(String sectionId) async {
    final rows = await (_db.select(_db.topics)
          ..where((tbl) =>
              tbl.sectionId.equals(sectionId) & tbl.parentTopicId.isNull())
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .get();
    return rows.map(_mapRow).toList();
  }

  Stream<List<domain.Topic>> watchSubtopics(String parentTopicId) {
    return (_db.select(_db.topics)
          ..where((tbl) => tbl.parentTopicId.equals(parentTopicId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  Future<domain.Topic> createTopic({
    required String sectionId,
    String? parentTopicId,
    required String name,
    int? sortOrder,
  }) async {
    final now = nowUtc();
    final effectiveSortOrder = sortOrder ??
        await _getNextSortOrder(sectionId, parentTopicId: parentTopicId);
    final topic = domain.Topic(
      id: _uuid.v4(),
      sectionId: sectionId,
      parentTopicId: parentTopicId,
      name: name.trim(),
      status: TopicStatus.notStarted,
      sortOrder: effectiveSortOrder,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.topics).insert(TopicsCompanion.insert(
          id: topic.id,
          sectionId: topic.sectionId,
          parentTopicId: drift.Value(topic.parentTopicId),
          name: topic.name,
          status: topic.status.index,
          notes: drift.Value(topic.notes),
          sortOrder: topic.sortOrder,
          createdAt: topic.createdAt,
          updatedAt: topic.updatedAt,
        ));

    return topic;
  }

  Future<int> _getNextSortOrder(
    String sectionId, {
    String? parentTopicId,
  }) async {
    final maxExp = _db.topics.sortOrder.max();
    final query = _db.selectOnly(_db.topics)
      ..addColumns([maxExp])
      ..where(parentTopicId == null
          ? (_db.topics.sectionId.equals(sectionId) &
              _db.topics.parentTopicId.isNull())
          : _db.topics.parentTopicId.equals(parentTopicId));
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

  /// Resolves the ancestor chain (root → parent → topic) for breadcrumb/index display.
  Future<List<domain.Topic>> getTopicAncestors(String topicId) async {
    final chain = <domain.Topic>[];
    String? cursor = topicId;
    final visited = <String>{};
    while (cursor != null && visited.add(cursor)) {
      final t = await getTopic(cursor);
      if (t == null) break;
      chain.insert(0, t);
      cursor = t.parentTopicId;
    }
    return chain;
  }

  /// Computes a hierarchical display index like `01.02.01` dynamically from sibling order.
  Future<String> computeDisplayIndex(domain.Topic topic) async {
    final section = await (_db.select(_db.sections)
          ..where((t) => t.id.equals(topic.sectionId)))
        .getSingleOrNull();
    final parts = <String>[];
    if (section != null) {
      final sections = await (_db.select(_db.sections)
            ..where((t) => t.subjectId.equals(section.subjectId))
            ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
          .get();
      final sIdx = sections.indexWhere((s) => s.id == section.id);
      parts.add((sIdx >= 0 ? sIdx + 1 : 1).toString().padLeft(2, '0'));
    }

    final ancestors = await getTopicAncestors(topic.id);
    for (final node in ancestors) {
      final siblings = await (_db.select(_db.topics)
            ..where((t) => node.parentTopicId == null
                ? (t.sectionId.equals(node.sectionId) &
                    t.parentTopicId.isNull())
                : t.parentTopicId.equals(node.parentTopicId!))
            ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
          .get();
      final idx = siblings.indexWhere((t) => t.id == node.id);
      parts.add((idx >= 0 ? idx + 1 : 1).toString().padLeft(2, '0'));
    }

    return parts.join('.');
  }

  Future<void> updateTopic(domain.Topic topic) async {
    await (_db.update(_db.topics)..where((t) => t.id.equals(topic.id))).write(
      TopicsCompanion(
        name: drift.Value(topic.name.trim()),
        status: drift.Value(topic.status.index),
        notes: drift.Value(topic.notes),
        sortOrder: drift.Value(topic.sortOrder),
        parentTopicId: drift.Value(topic.parentTopicId),
        updatedAt: drift.Value(nowUtc()),
      ),
    );
  }

  Future<List<String>> _collectDescendantIds(String rootTopicId) async {
    final collected = <String>[];
    final queue = <String>[rootTopicId];
    final seen = <String>{rootTopicId};

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      final children = await (_db.select(_db.topics)
            ..where((t) => t.parentTopicId.equals(current)))
          .get();
      for (final child in children) {
        if (seen.add(child.id)) {
          collected.add(child.id);
          queue.add(child.id);
        }
      }
    }
    return collected;
  }

  Future<TopicDeleteImpact> getDeleteImpact(String topicId) async {
    final descendants = await _collectDescendantIds(topicId);
    final allIds = [topicId, ...descendants];

    final fcExp = _db.flashcards.id.count();
    final fcRow = await (_db.selectOnly(_db.flashcards)
          ..addColumns([fcExp])
          ..where(_db.flashcards.topicId.isIn(allIds)))
        .getSingle();

    final matExp = _db.studyMaterials.id.count();
    final matRow = await (_db.selectOnly(_db.studyMaterials)
          ..addColumns([matExp])
          ..where(_db.studyMaterials.topicId.isIn(allIds)))
        .getSingle();

    final sessExp = _db.studySessions.id.count();
    final sessRow = await (_db.selectOnly(_db.studySessions)
          ..addColumns([sessExp])
          ..where(_db.studySessions.topicId.isIn(allIds)))
        .getSingle();

    return TopicDeleteImpact(
      subtopicCount: descendants.length,
      flashcardCount: fcRow.read(fcExp) ?? 0,
      materialCount: matRow.read(matExp) ?? 0,
      sessionCount: sessRow.read(sessExp) ?? 0,
    );
  }

  Future<void> deleteTopic(String id) async {
    final localMaterialUris = <String>[];

    await _db.transaction(() async {
      final descendants = await _collectDescendantIds(id);
      final allIds = [id, ...descendants];

      final materials = await (_db.select(_db.studyMaterials)
            ..where((t) => t.topicId.isIn(allIds)))
          .get();
      for (final m in materials) {
        if (m.type == StudyMaterialType.localFile.index) {
          localMaterialUris.add(m.uri);
        }
      }

      await (_db.delete(_db.reviewAttempts)
            ..where((t) => t.topicId.isIn(allIds)))
          .go();
      await (_db.delete(_db.reviewSchedules)
            ..where((t) => t.topicId.isIn(allIds)))
          .go();
      await (_db.delete(_db.flashcards)..where((t) => t.topicId.isIn(allIds)))
          .go();
      await (_db.delete(_db.studyMaterials)
            ..where((t) => t.topicId.isIn(allIds)))
          .go();
      await (_db.delete(_db.studySessions)
            ..where((t) => t.topicId.isIn(allIds)))
          .go();
      // Delete descendants deepest-first, then root.
      for (final childId in descendants.reversed) {
        await (_db.delete(_db.topics)..where((t) => t.id.equals(childId))).go();
      }
      await (_db.delete(_db.topics)..where((t) => t.id.equals(id))).go();
    });

    if (localMaterialUris.isNotEmpty && _materialRepo != null) {
      await _materialRepo.deleteLocalFiles(localMaterialUris);
    }
  }

  Future<void> updateTopicOrders(List<domain.Topic> orderedTopics) async {
    final now = nowUtc();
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
