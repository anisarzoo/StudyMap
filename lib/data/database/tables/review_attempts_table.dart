import 'package:drift/drift.dart';
import 'review_schedules_table.dart';
import 'topics_table.dart';

class ReviewAttempts extends Table {
  TextColumn get id => text()();
  TextColumn get reviewScheduleId => text().references(ReviewSchedules, #id)();
  TextColumn get topicId => text().references(Topics, #id)();
  IntColumn get stage => integer()();
  DateTimeColumn get completedAt => dateTime()();
  IntColumn get durationSeconds => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
