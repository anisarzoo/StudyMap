import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  
  static const int focusTimerId = 100;

  Future<void> init() async {
    _configureLocalTimeZone();
    
    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    final DarwinInitializationSettings initializationSettingsDarwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
    );
    
    await requestPermissions();
  }

  Future<void> requestPermissions() async {
    final androidImplementation = flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      // On Android 12+, this also helps if exact alarms are needed
      await androidImplementation.requestExactAlarmsPermission();
    }
  }

  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    try {
      final timeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZone.toString()));
    } catch (e) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  Future<void> scheduleTimerCompletion(int secondsFromNow, String title, String body) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'focus_timer_channel',
      'Focus Timer',
      channelDescription: 'Notifications for completed focus sessions',
      importance: Importance.max,
      priority: Priority.high,
    );
    final DarwinNotificationDetails darwinDetails = DarwinNotificationDetails();
    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id: focusTimerId,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.now(tz.local).add(Duration(seconds: secondsFromNow)),
        notificationDetails: platformDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Failed to schedule notification: $e');
    }
  }

  Future<void> cancelTimerCompletion() async {
    try {
      await flutterLocalNotificationsPlugin.cancel(id: focusTimerId);
    } catch (e) {
      debugPrint('Failed to cancel notification: $e');
    }
  }

  static const int dailyReminderBaseId = 200;

  Future<void> scheduleDailyReviewSummary(int dueCount, List<String> subjects, TimeOfDay time) async {
    // Cancel existing
    await cancelDailyReminders();

    if (dueCount == 0) return; // Nothing due

    // Format the message
    String body;
    if (subjects.isEmpty) {
      body = 'You have $dueCount review${dueCount == 1 ? '' : 's'} waiting for you.';
    } else {
      final subjectList = subjects.take(3).join(', ');
      final remaining = subjects.length - 3;
      if (remaining > 0) {
        body = '$subjectList + $remaining more.';
      } else {
        body = subjectList;
      }
      body = 'You have $dueCount reviews due today.\n$body';
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    
    // If it's already past the time today, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    final androidDetails = const AndroidNotificationDetails(
      'daily_review_channel',
      'Daily Reviews',
      channelDescription: 'Daily reminders for due reviews',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    final platformDetails = NotificationDetails(android: androidDetails, iOS: const DarwinNotificationDetails());

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id: dailyReminderBaseId, // Day 1 accurate notification
        title: 'Review time 📚',
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: platformDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );

      // Schedule generic fallbacks for the next 3 days just in case they don't open the app
      await _scheduleFallbackReminders(time, scheduledDate);
    } catch (e) {
      debugPrint('Failed to schedule daily review: $e');
    }
  }

  Future<void> _scheduleFallbackReminders(TimeOfDay time, tz.TZDateTime firstScheduledDate) async {
    final androidDetails = const AndroidNotificationDetails(
      'daily_review_channel',
      'Daily Reviews',
      channelDescription: 'Daily reminders for due reviews',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    final platformDetails = NotificationDetails(android: androidDetails, iOS: const DarwinNotificationDetails());

    for (int i = 1; i <= 3; i++) {
      try {
        await flutterLocalNotificationsPlugin.zonedSchedule(
          id: dailyReminderBaseId + i,
          title: 'Stay on track 🚀',
          body: 'You still have reviews waiting for you. Don\'t break your streak!',
          scheduledDate: firstScheduledDate.add(Duration(days: i)),
          notificationDetails: platformDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (e) {
        debugPrint('Failed to schedule fallback reminder: $e');
      }
    }
  }

  Future<void> cancelDailyReminders() async {
    for (int i = 0; i <= 3; i++) {
      try {
        await flutterLocalNotificationsPlugin.cancel(id: dailyReminderBaseId + i);
      } catch (e) {
        debugPrint('Failed to cancel daily reminder $i: $e');
      }
    }
  }
}
