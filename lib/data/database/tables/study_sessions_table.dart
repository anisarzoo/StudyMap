import 'package:drift/drift.dart';
import 'subjects_table.dart';
import 'sections_table.dart';
import 'topics_table.dart';

class StudySessions extends Table {
  TextColumn get id => text()();
  TextColumn get subjectId => text().references(Subjects, #id)();
  TextColumn get sectionId => text().references(Sections, #id)();
  TextColumn get topicId => text().references(Topics, #id)();
  IntColumn get activityType => integer()();
  IntColumn get status => integer()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get pausedAt => dateTime().nullable()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get totalPausedDurationSeconds => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get targetDurationSeconds => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
