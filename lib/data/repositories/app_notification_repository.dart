import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../models/app_notification.dart' as domain;

final appNotificationRepositoryProvider =
    Provider<AppNotificationRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return AppNotificationRepository(db);
});

class AppNotificationRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  AppNotificationRepository(this._db);

  Stream<List<domain.AppNotification>> watchAllNotifications() {
    return (_db.select(_db.appNotifications)
          ..orderBy([
            (t) => drift.OrderingTerm(
                expression: t.createdAt, mode: drift.OrderingMode.desc)
          ]))
        .watch()
        .map((rows) => rows
            .map((row) => domain.AppNotification(
                  id: row.id,
                  title: row.title,
                  message: row.message,
                  type: row.type,
                  relatedId: row.relatedId,
                  isRead: row.isRead,
                  createdAt: row.createdAt,
                ))
            .toList());
  }

  Stream<int> watchUnreadCount() {
    final countExp = _db.appNotifications.id.count();
    final query = _db.selectOnly(_db.appNotifications)
      ..addColumns([countExp])
      ..where(_db.appNotifications.isRead.equals(false));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Future<bool> hasNotificationForToday(String type) async {
    final startOfDay = startOfLocalDay(DateTime.now());
    final endOfDay = addCalendarDays(startOfDay, 1);

    final query = _db.select(_db.appNotifications)
      ..where((t) =>
          t.type.equals(type) &
          t.createdAt.isBiggerOrEqualValue(startOfDay) &
          t.createdAt.isSmallerThanValue(endOfDay));

    final result = await query.get();
    return result.isNotEmpty;
  }

  Future<domain.AppNotification> createNotification({
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) async {
    final notification = domain.AppNotification(
      id: _uuid.v4(),
      title: title,
      message: message,
      type: type,
      relatedId: relatedId,
      isRead: false,
      createdAt: DateTime.now(),
    );

    await _db
        .into(_db.appNotifications)
        .insert(AppNotificationsCompanion.insert(
          id: notification.id,
          title: notification.title,
          message: notification.message,
          type: notification.type,
          relatedId: drift.Value(notification.relatedId),
          isRead: const drift.Value(false),
          createdAt: notification.createdAt,
        ));

    return notification;
  }

  Future<void> restoreNotification(domain.AppNotification notification) async {
    await _db.into(_db.appNotifications).insertOnConflictUpdate(
          AppNotificationsCompanion.insert(
            id: notification.id,
            title: notification.title,
            message: notification.message,
            type: notification.type,
            relatedId: drift.Value(notification.relatedId),
            isRead: drift.Value(notification.isRead),
            createdAt: notification.createdAt,
          ),
        );
  }

  Future<void> markAsRead(String id) async {
    await (_db.update(_db.appNotifications)..where((t) => t.id.equals(id)))
        .write(const AppNotificationsCompanion(isRead: drift.Value(true)));
  }

  Future<void> markAllAsRead() async {
    await (_db.update(_db.appNotifications)
          ..where((t) => t.isRead.equals(false)))
        .write(const AppNotificationsCompanion(isRead: drift.Value(true)));
  }

  Future<void> deleteNotification(String id) async {
    await (_db.delete(_db.appNotifications)..where((t) => t.id.equals(id)))
        .go();
  }

  Future<void> deleteAllNotifications() async {
    await _db.delete(_db.appNotifications).go();
  }
}
