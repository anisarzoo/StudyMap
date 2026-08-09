import 'package:drift/drift.dart';

@DataClassName('AppNotification')
class AppNotifications extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get message => text()();
  TextColumn get type => text()(); // e.g., 'daily_digest', 'system', 'review_due'
  TextColumn get relatedId => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
