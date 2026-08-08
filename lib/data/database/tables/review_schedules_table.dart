import 'package:drift/drift.dart';
import 'topics_table.dart';

class ReviewSchedules extends Table {
  TextColumn get id => text()();
  TextColumn get topicId => text().references(Topics, #id)();
  DateTimeColumn get anchorDate => dateTime()();
  IntColumn get currentStage => integer()();
  DateTimeColumn get nextReviewDate => dateTime()();
  TextColumn get completedStages => text()(); // Store as JSON string or comma-separated
  IntColumn get status => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
