import 'package:drift/drift.dart';

class DailyStudySummaries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  IntColumn get totalStudySeconds =>
      integer().withDefault(const Constant(0))();
  IntColumn get sessionsCompleted =>
      integer().withDefault(const Constant(0))();
  IntColumn get topicsStudied => integer().withDefault(const Constant(0))();
  IntColumn get reviewsCompleted => integer().withDefault(const Constant(0))();
  IntColumn get flashcardsReviewed =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [{date}];
}
