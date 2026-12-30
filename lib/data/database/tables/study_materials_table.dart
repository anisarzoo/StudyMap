import 'package:drift/drift.dart';
import 'topics_table.dart';

class StudyMaterials extends Table {
  TextColumn get id => text()();
  TextColumn get topicId =>
      text().references(Topics, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  IntColumn get type => integer()(); // Map StudyMaterialType enum index
  TextColumn get uri => text()(); // Relative local path or web URL
  IntColumn get fileSizeBytes => integer().nullable()();
  TextColumn get fileExtension => text().nullable()();
  IntColumn get lastPage => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
