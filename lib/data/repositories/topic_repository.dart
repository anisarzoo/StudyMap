import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/topic.dart' as domain;
import '../../core/enums/topic_status.dart';
import '../database/database_provider.dart';

final topicRepositoryProvider = Provider<TopicRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return TopicRepository(db);
});

final topicFutureProvider = FutureProvider.family<domain.Topic?, String>((ref, id) {
  return ref.watch(topicRepositoryProvider).getTopic(id);
});

class TopicRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  TopicRepository(this._db);

  Stream<List<domain.Topic>> watchTopicsForSection(String sectionId) {
    return (_db.select(_db.topics)
          ..where((tbl) => tbl.sectionId.equals(sectionId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .watch()
        .map((rows) => rows.map((row) => domain.Topic(
              id: row.id,
              sectionId: row.sectionId,
              name: row.name,
              status: TopicStatus.values[row.status],
              notes: row.notes,
              sortOrder: row.sortOrder,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
            )).toList());
  }

  Future<List<domain.Topic>> getTopicsBySection(String sectionId) async {
    final rows = await (_db.select(_db.topics)
          ..where((tbl) => tbl.sectionId.equals(sectionId))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.sortOrder)]))
        .get();

    return rows.map((row) => domain.Topic(
      id: row.id,
      sectionId: row.sectionId,
      name: row.name,
      status: TopicStatus.values[row.status],
      notes: row.notes,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    )).toList();
  }

  Future<domain.Topic> createTopic({
    required String sectionId,
    required String name,
    required int sortOrder,
  }) async {
    final now = DateTime.now();
    final topic = domain.Topic(
      id: _uuid.v4(),
      sectionId: sectionId,
      name: name,
      status: TopicStatus.notStarted,
      sortOrder: sortOrder,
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

  Future<domain.Topic?> getTopic(String id) async {
    final row = await (_db.select(_db.topics)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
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

  Future<List<domain.Topic>> getInProgressTopics() async {
    final rows = await (_db.select(_db.topics)
          ..where((tbl) => tbl.status.equals(TopicStatus.inProgress.index))
          ..orderBy([(t) => drift.OrderingTerm(expression: t.updatedAt, mode: drift.OrderingMode.desc)]))
        .get();

    return rows.map((row) => domain.Topic(
      id: row.id,
      sectionId: row.sectionId,
      name: row.name,
      status: TopicStatus.values[row.status],
      notes: row.notes,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    )).toList();
  }

  Future<void> updateTopic(domain.Topic topic) async {
    final now = DateTime.now();
    final updatedTopic = topic.copyWith(updatedAt: now);
    
    await (_db.update(_db.topics)..where((t) => t.id.equals(updatedTopic.id))).write(
      TopicsCompanion(
        name: drift.Value(updatedTopic.name),
        status: drift.Value(updatedTopic.status.index),
        notes: drift.Value(updatedTopic.notes),
        sortOrder: drift.Value(updatedTopic.sortOrder),
        updatedAt: drift.Value(updatedTopic.updatedAt),
      ),
    );
  }

  Future<void> deleteTopic(String id) async {
    await (_db.delete(_db.topics)..where((t) => t.id.equals(id))).go();
  }

  Future<void> updateTopicOrders(List<domain.Topic> orderedTopics) async {
    await _db.batch((batch) {
      for (int i = 0; i < orderedTopics.length; i++) {
        final topic = orderedTopics[i].copyWith(sortOrder: i);
        batch.replace(_db.topics, TopicsCompanion.insert(
          id: topic.id,
          sectionId: topic.sectionId,
          name: topic.name,
          status: topic.status.index,
          notes: drift.Value(topic.notes),
          sortOrder: topic.sortOrder,
          createdAt: topic.createdAt,
          updatedAt: topic.updatedAt,
        ));
      }
    });
  }
}
