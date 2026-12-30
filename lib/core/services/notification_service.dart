import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../utils/date_utils.dart';
import '../utils/duration_utils.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final ValueNotifier<String?> pendingRoute = ValueNotifier<String?>(null);

  static const int focusTimerId = 100;
  static const int ongoingFocusId = 101;
  static const int dailyReminderBaseId = 200;

  static const String payloadFocus = 'route:/focus';
  static const String payloadReviews = 'route:/reviews';

  bool _initialized = false;
  bool _exactAlarmPermissionRequested = false;

  Future<void> init() async {
    if (_initialized) return;
    await _configureLocalTimeZone();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('ic_notification');
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    final launchDetails =
        await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchDetails?.notificationResponse != null) {
      _handleNotificationResponse(launchDetails!.notificationResponse!);
    }

    _initialized = true;
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.startsWith('route:')) {
      pendingRoute.value = payload.substring('route:'.length);
    }
  }

  Future<void> requestPermissions({bool requestExactAlarms = false}) async {
    final androidImplementation = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      if (requestExactAlarms && !_exactAlarmPermissionRequested) {
        _exactAlarmPermissionRequested = true;
        await androidImplementation.requestExactAlarmsPermission();
      }
    }
  }

  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    try {
      final timeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZone.identifier));
    } catch (e) {
      debugPrint('Failed to configure local timezone, falling back to UTC: $e');
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  /// Displays a silent persistent Android notification with a live chronometer
  /// while a Focus session is actively running in the background.
  Future<void> showOngoingFocusNotification({
    required String title,
    required String body,
    required DateTime chronometerStart,
    bool countDown = false,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      'focus_ongoing_channel',
      'Active Focus Session',
      channelDescription: 'Shows progress of your active focus session',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      usesChronometer: true,
      chronometerCountDown: countDown,
      when: chronometerStart.millisecondsSinceEpoch,
      icon: 'ic_notification',
    );
    final platformDetails = NotificationDetails(android: androidDetails);

    try {
      await flutterLocalNotificationsPlugin.show(
        id: ongoingFocusId,
        title: title,
        body: body,
        notificationDetails: platformDetails,
        payload: payloadFocus,
      );
    } catch (e) {
      debugPrint('Failed to show ongoing focus notification: $e');
    }
  }

  Future<void> cancelOngoingFocusNotification() async {
    try {
      await flutterLocalNotificationsPlugin.cancel(id: ongoingFocusId);
    } catch (e) {
      debugPrint('Failed to cancel ongoing focus notification: $e');
    }
  }

  Future<void> _scheduleWithExactFallback({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    String? payload,
  }) async {
    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } on PlatformException catch (e) {
      debugPrint('Exact alarm unavailable ($e), retrying inexact.');
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  Future<void> scheduleTimerCompletion(
    int secondsFromNow,
    String title,
    String body,
  ) async {
    if (secondsFromNow <= 0) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'focus_timer_channel',
      'Focus Timer',
      channelDescription: 'Notifications for completed focus sessions',
      importance: Importance.max,
      priority: Priority.high,
      icon: 'ic_notification',
    );
    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _scheduleWithExactFallback(
        id: focusTimerId,
        title: title,
        body: body,
        scheduledDate:
            tz.TZDateTime.now(tz.local).add(Duration(seconds: secondsFromNow)),
        details: platformDetails,
        payload: payloadFocus,
      );
    } catch (e) {
      debugPrint('Failed to schedule focus timer notification: $e');
    }
  }

  Future<void> cancelTimerCompletion() async {
    try {
      await flutterLocalNotificationsPlugin.cancel(id: focusTimerId);
    } catch (e) {
      debugPrint('Failed to cancel focus timer notification: $e');
    }
  }

  Future<void> scheduleDailyReviewSummary(
    int dueCount,
    List<String> subjects,
    TimeOfDay time,
  ) async {
    await cancelDailyReminders();
    if (dueCount <= 0) return;

    final countLabel = pluralize(dueCount, 'review');
    String body;
    if (subjects.isEmpty) {
      body = 'You have $countLabel due today.';
    } else {
      final subjectList = subjects.take(3).join(', ');
      final remaining = subjects.length - 3;
      final suffix = remaining > 0 ? ' + $remaining more' : '';
      body = 'You have $countLabel due today.\n$subjectList$suffix.';
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (!scheduledDate.isAfter(now)) {
      final nextDay = addCalendarDays(DateTime(now.year, now.month, now.day), 1);
      scheduledDate = tz.TZDateTime(
        tz.local,
        nextDay.year,
        nextDay.month,
        nextDay.day,
        time.hour,
        time.minute,
      );
    }

    const androidDetails = AndroidNotificationDetails(
      'daily_review_channel',
      'Daily Reviews',
      channelDescription: 'Daily reminders for due reviews',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: 'ic_notification',
    );
    const platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _scheduleWithExactFallback(
        id: dailyReminderBaseId,
        title: 'Reviews Due',
        body: body,
        scheduledDate: scheduledDate,
        details: platformDetails,
        payload: payloadReviews,
      );

      await _scheduleFallbackReminders(scheduledDate, platformDetails, time);
    } catch (e) {
      debugPrint('Failed to schedule daily review notification: $e');
    }
  }

  Future<void> _scheduleFallbackReminders(
    tz.TZDateTime firstScheduledDate,
    NotificationDetails platformDetails,
    TimeOfDay time,
  ) async {
    for (int i = 1; i <= 3; i++) {
      try {
        final day = addCalendarDays(
          DateTime(
            firstScheduledDate.year,
            firstScheduledDate.month,
            firstScheduledDate.day,
          ),
          i,
        );
        final nextDate = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          time.hour,
          time.minute,
        );
        await _scheduleWithExactFallback(
          id: dailyReminderBaseId + i,
          title: 'Pending Reviews',
          body: 'You still have reviews waiting for you in StudyMap.',
          scheduledDate: nextDate,
          details: platformDetails,
          payload: payloadReviews,
        );
      } catch (e) {
        debugPrint('Failed to schedule fallback reminder $i: $e');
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
