import 'package:drift/drift.dart';
import 'sections_table.dart';

class Topics extends Table {
  TextColumn get id => text()();
  TextColumn get sectionId =>
      text().references(Sections, #id, onDelete: KeyAction.cascade)();
  TextColumn get parentTopicId => text()
      .nullable()
      .references(Topics, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get status => integer()(); // Map TopicStatus enum
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
