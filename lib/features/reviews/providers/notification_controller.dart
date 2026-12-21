import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/review_schedule.dart';
import '../../../data/repositories/app_notification_repository.dart';
import '../../../data/repositories/review_schedule_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../settings/providers/settings_provider.dart';

final notificationControllerProvider = Provider<NotificationController>((ref) {
  final controller = NotificationController(ref);
  ref.onDispose(() => controller.dispose());
  return controller;
});

class NotificationController {
  final Ref _ref;
  StreamSubscription<List<ReviewSchedule>>? _scheduleSub;
  List<ReviewSchedule> _latestSchedules = const [];
  bool _hasReceivedSchedules = false;

  NotificationController(this._ref) {
    _init();
  }

  void _init() {
    _ref.listen(settingsProvider, (previous, next) {
      if (previous?.dailyRemindersEnabled != next.dailyRemindersEnabled ||
          previous?.dailyReminderTime != next.dailyReminderTime) {
        _recalculate();
      }
    });

    final repo = _ref.read(reviewScheduleRepositoryProvider);
    _scheduleSub = repo.watchAllActiveSchedules().listen((schedules) {
      _latestSchedules = schedules;
      _hasReceivedSchedules = true;
      _recalculate();
    });
  }

  Future<void> _recalculate() async {
    final settings = _ref.read(settingsProvider);

    if (!settings.dailyRemindersEnabled) {
      await NotificationService().cancelDailyReminders();
      return;
    }

    if (!_hasReceivedSchedules) {
      return;
    }

    final parts = settings.dailyReminderTime.split(':');
    final time = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );

    // Count reviews overdue or due by end of today (local calendar day).
    final cutoff = endOfLocalDay(DateTime.now());
    final dueSchedules = _latestSchedules
        .where((s) => !s.nextReviewDate.isAfter(cutoff))
        .toList();

    final dueCount = dueSchedules.length;
    if (dueCount == 0) {
      await NotificationService().scheduleDailyReviewSummary(0, const [], time);
      return;
    }

    final subjectNames = <String>{};
    final topicRepo = _ref.read(topicRepositoryProvider);
    final sectionRepo = _ref.read(sectionRepositoryProvider);
    final subjectRepo = _ref.read(subjectRepositoryProvider);

    for (final schedule in dueSchedules) {
      final topic = await topicRepo.getTopic(schedule.topicId);
      if (topic == null) continue;
      final section = await sectionRepo.getSection(topic.sectionId);
      if (section == null) continue;
      final subject = await subjectRepo.getSubject(section.subjectId);
      if (subject != null && !subject.isArchived) {
        subjectNames.add(subject.name);
      }
    }

    await NotificationService()
        .scheduleDailyReviewSummary(dueCount, subjectNames.toList(), time);

    final notificationRepo = _ref.read(appNotificationRepositoryProvider);
    final hasNotifiedToday =
        await notificationRepo.hasNotificationForToday('daily_digest');
    if (!hasNotifiedToday) {
      final subjectText =
          subjectNames.isNotEmpty ? ' (${subjectNames.join(", ")})' : '';
      await notificationRepo.createNotification(
        title: 'Daily Review Reminder',
        message:
            'You have ${pluralize(dueCount, 'review')} waiting for you today$subjectText.',
        type: 'daily_digest',
        relatedId: dueCount == 1 ? dueSchedules.first.topicId : null,
      );
    }
  }

  void dispose() {
    _scheduleSub?.cancel();
  }
}
