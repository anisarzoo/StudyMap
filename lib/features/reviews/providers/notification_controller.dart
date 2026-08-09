import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/app_notification_repository.dart';

final notificationControllerProvider = Provider<NotificationController>((ref) {
  final controller = NotificationController(ref);
  ref.onDispose(() => controller.dispose());
  return controller;
});

class NotificationController {
  final Ref _ref;
  StreamSubscription? _scheduleSub;

  NotificationController(this._ref) {
    _init();
  }

  void _init() {
    // Listen to changes in settings (enabled flag or time)
    _ref.listen(settingsProvider, (previous, next) {
      if (previous?.dailyRemindersEnabled != next.dailyRemindersEnabled ||
          previous?.dailyReminderTime != next.dailyReminderTime) {
        _recalculate();
      }
    });

    // Listen to the active schedules stream
    final repo = _ref.read(reviewScheduleRepositoryProvider);
    _scheduleSub = repo.watchAllActiveSchedules().listen((schedules) {
      _recalculate(schedules: schedules);
    });
  }

  Future<void> _recalculate({List<dynamic>? schedules}) async {
    final settings = _ref.read(settingsProvider);
    
    if (!settings.dailyRemindersEnabled) {
      await NotificationService().cancelDailyReminders();
      return;
    }

    // Parse the reminder time
    final parts = settings.dailyReminderTime.split(':');
    final time = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );

    // Get schedules if not provided
    List<dynamic> activeSchedules = schedules ?? [];
    if (schedules == null) {
      // If we don't have it, we just return and wait for the stream to push.
      return;
    }

    // A review is due tomorrow if its nextReviewDate is <= tomorrow's end of day
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day, 23, 59, 59).add(const Duration(days: 1));

    final dueSchedules = activeSchedules.where((s) => s.nextReviewDate.isBefore(cutoff)).toList();
    
    final dueCount = dueSchedules.length;

    if (dueCount == 0) {
      await NotificationService().scheduleDailyReviewSummary(0, [], time);
      return;
    }

    // Extract subjects to create the summary string
    Set<String> subjectNames = {};
    
    for (final schedule in dueSchedules.take(5)) {
      final topic = await _ref.read(topicRepositoryProvider).getTopic(schedule.topicId);
      if (topic != null) {
        final section = await _ref.read(sectionRepositoryProvider).getSection(topic.sectionId);
        if (section != null) {
          final subject = await _ref.read(subjectRepositoryProvider).watchSubject(section.subjectId).first;
          if (subject != null) {
            subjectNames.add(subject.name);
          }
        }
      }
    }

    await NotificationService().scheduleDailyReviewSummary(dueCount, subjectNames.toList(), time);

    // Also add an in-app notification if we haven't today
    final notificationRepo = _ref.read(appNotificationRepositoryProvider);
    final hasNotifiedToday = await notificationRepo.hasNotificationForToday('daily_digest');
    if (!hasNotifiedToday) {
      final subjectText = subjectNames.isNotEmpty ? ' (${subjectNames.join(", ")})' : '';
      await notificationRepo.createNotification(
        title: 'Daily Review Reminder',
        message: 'You have $dueCount reviews waiting for you today$subjectText. Stay focused!',
        type: 'daily_digest',
        relatedId: null, // Doesn't point to a specific topic
      );
    }
  }

  void dispose() {
    _scheduleSub?.cancel();
  }
}
