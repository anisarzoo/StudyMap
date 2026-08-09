import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/repositories/app_notification_repository.dart';

final appNotificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final repo = ref.watch(appNotificationRepositoryProvider);
  return repo.watchAllNotifications();
});

final unreadNotificationCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(appNotificationRepositoryProvider);
  return repo.watchUnreadCount();
});
