import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/subjects_table.dart';
import 'tables/sections_table.dart';
import 'tables/topics_table.dart';
import 'tables/flashcards_table.dart';
import 'tables/study_sessions_table.dart';
import 'tables/review_schedules_table.dart';
import 'tables/review_attempts_table.dart';
import 'tables/daily_study_summaries_table.dart';
import 'tables/app_notifications_table.dart';
import 'tables/study_materials_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Subjects,
  Sections,
  Topics,
  Flashcards,
  StudySessions,
  ReviewSchedules,
  ReviewAttempts,
  DailyStudySummaries,
  AppNotifications,
  StudyMaterials,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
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
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'studymap.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
