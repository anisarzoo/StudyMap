import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/app_notifications_table.dart';
import 'tables/flashcards_table.dart';
import 'tables/review_attempts_table.dart';
import 'tables/review_schedules_table.dart';
import 'tables/sections_table.dart';
import 'tables/study_materials_table.dart';
import 'tables/study_sessions_table.dart';
import 'tables/subjects_table.dart';
import 'tables/topics_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Subjects,
  Sections,
  Topics,
  Flashcards,
  StudySessions,
  ReviewSchedules,
  ReviewAttempts,
  AppNotifications,
  StudyMaterials,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexes();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(appNotifications);
          }
          if (from < 3) {
            await m.addColumn(topics, topics.notes);
          }
          if (from < 4) {
            await m.createTable(studyMaterials);
          }
          if (from < 5) {
            await customStatement('''
              DELETE FROM review_schedules
              WHERE rowid NOT IN (
                SELECT MIN(rowid) FROM review_schedules GROUP BY topic_id
              )
            ''');
            await _createIndexes();
          }
          if (from < 6) {
            await m.addColumn(topics, topics.parentTopicId);
            await m.addColumn(flashcards, flashcards.easeFactor);
            await m.addColumn(flashcards, flashcards.intervalDays);
            await m.addColumn(studyMaterials, studyMaterials.lastPage);
            await customStatement('DROP TABLE IF EXISTS daily_study_summaries');
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_topics_parent_topic_id ON topics(parent_topic_id)',
            );
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _createIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_sections_subject_id ON sections(subject_id)',
      'CREATE INDEX IF NOT EXISTS idx_topics_section_id ON topics(section_id)',
      'CREATE INDEX IF NOT EXISTS idx_topics_parent_topic_id ON topics(parent_topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_topics_status ON topics(status)',
      'CREATE INDEX IF NOT EXISTS idx_flashcards_topic_id ON flashcards(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_flashcards_due_at ON flashcards(due_at)',
      'CREATE INDEX IF NOT EXISTS idx_flashcards_status ON flashcards(status)',
      'CREATE INDEX IF NOT EXISTS idx_study_sessions_subject_id ON study_sessions(subject_id)',
      'CREATE INDEX IF NOT EXISTS idx_study_sessions_section_id ON study_sessions(section_id)',
      'CREATE INDEX IF NOT EXISTS idx_study_sessions_topic_id ON study_sessions(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_study_sessions_status_ended ON study_sessions(status, ended_at)',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_review_schedules_topic_id ON review_schedules(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_review_schedules_status_next ON review_schedules(status, next_review_date)',
      'CREATE INDEX IF NOT EXISTS idx_review_attempts_schedule_id ON review_attempts(review_schedule_id)',
      'CREATE INDEX IF NOT EXISTS idx_review_attempts_topic_id ON review_attempts(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_review_attempts_completed_at ON review_attempts(completed_at)',
      'CREATE INDEX IF NOT EXISTS idx_study_materials_topic_id ON study_materials(topic_id)',
    ];
    for (final sql in statements) {
      await customStatement(sql);
    }
  }

  Future<void> checkpointWal() async {
    await customStatement('PRAGMA wal_checkpoint(FULL)');
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'studymap.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
