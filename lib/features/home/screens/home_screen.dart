import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/study_session.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/study_session_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../auth/services/auth_service.dart';
import '../../focus/providers/timer_provider.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/home_providers.dart';
import '../providers/notification_providers.dart';
import '../providers/todays_plan_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  StudyActivityType _resolveActivity(String? name) {
    for (final value in StudyActivityType.values) {
      if (value.name == name) return value;
    }
    return StudyActivityType.reading;
  }

  Future<void> _quickStart(
    BuildContext context,
    WidgetRef ref,
    String topicId,
    StudyActivityType activity,
    int? durationSeconds,
  ) async {
    final timer = ref.read(timerProvider);
    if (timer.hasSession) {
      context.push('/focus');
      return;
    }

    final topic = await ref.read(topicRepositoryProvider).getTopic(topicId);
    if (topic == null) return;
    final section =
        await ref.read(sectionRepositoryProvider).getSection(topic.sectionId);
    if (section == null) return;

    final session = await ref.read(studySessionRepositoryProvider).createSession(
          subjectId: section.subjectId,
          sectionId: section.id,
          topicId: topic.id,
          activityType: activity,
          targetDurationSeconds: durationSeconds,
        );
    await ref.read(timerProvider.notifier).startSession(
          session,
          isPomodoro: ref.read(settingsProvider).pomodoroMode &&
              durationSeconds != null,
          pomodoroRound: 1,
        );
    if (context.mounted) {
      context.push('/focus');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final rawName = user?.robustDisplayName;
    final userName =
        (rawName == null || rawName.trim().isEmpty) ? 'Guest' : rawName;
    final firstName = userName.split(' ').first;

    final hour = DateTime.now().hour;
    String greeting = 'Good morning, $firstName';
    if (hour >= 12 && hour < 17) {
      greeting = 'Good afternoon, $firstName';
    } else if (hour >= 17) {
      greeting = 'Good evening, $firstName';
    }

    final colorScheme = Theme.of(context).colorScheme;
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Search',
          onPressed: () => context.push('/search'),
        ),
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final unreadCount =
                  ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
              return IconButton(
                tooltip: 'Notifications',
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications_outlined),
                    if (unreadCount > 0)
                      Positioned(
                        right: 2,
                        top: 2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () => context.go('/home/notifications'),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                greeting,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Stay focused. Great things take time.',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              if (settings.lastTopicId != null) ...[
                const SizedBox(height: 16),
                _buildQuickStartBanner(context, ref, settings.lastTopicId!),
              ],
              const SizedBox(height: 20),
              _buildProgressCard(context, ref),
              const SizedBox(height: 16),
              _buildNextUpCard(context, ref),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) {
                        final topicsCount =
                            ref.watch(dueReviewsCountProvider).value ?? 0;
                        final cardsCount =
                            ref.watch(dueFlashcardsCountProvider).value ?? 0;
                        return _buildInfoCard(
                          context: context,
                          title: 'Reviews Due',
                          subtitle1: pluralize(topicsCount, 'topic'),
                          subtitle2: pluralize(cardsCount, 'flashcard'),
                          icon: Icons.checklist_rtl_rounded,
                          iconColor: Colors.purple.shade400,
                          onTap: () => context.go('/reviews'),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) {
                        final planAsync = ref.watch(todaysPlanProvider);
                        final count = planAsync.value?.length ?? 0;
                        return _buildInfoCard(
                          context: context,
                          title: "Today's Plan",
                          subtitle1: count > 0
                              ? pluralize(count, 'item')
                              : 'All caught up!',
                          subtitle2: count > 0 ? 'to study' : 'Nothing queued',
                          icon: Icons.format_list_bulleted_rounded,
                          iconColor: AppColors.success,
                          onTap: () => context.push('/home/todays-plan'),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recently Studied',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  InkWell(
                    onTap: () => context.push('/home/recent-sessions'),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text(
                        'View all',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildRecentList(context, ref),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStartBanner(
    BuildContext context,
    WidgetRef ref,
    String lastTopicId,
  ) {
    final topic = ref.watch(topicFutureProvider(lastTopicId)).valueOrNull;
    if (topic == null) return const SizedBox.shrink();
    final settings = ref.watch(settingsProvider);
    final activity = _resolveActivity(settings.lastActivityName);
    final durationLabel = settings.lastDurationSeconds != null
        ? '${settings.lastDurationSeconds! ~/ 60}m'
        : 'Stopwatch';

    return Material(
      color: AppColors.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _quickStart(
          context,
          ref,
          lastTopicId,
          activity,
          settings.lastDurationSeconds,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.bolt_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Start',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      '${topic.name} • ${activity.displayName} • $durationLabel',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill_rounded, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(todaySummaryProvider);
    final settings = ref.watch(settingsProvider);
    final totalSeconds = summaryAsync.value?.totalStudySeconds ?? 0;
    final goalSeconds = settings.dailyGoalMinutes * 60;
    final colorScheme = Theme.of(context).colorScheme;

    final progress =
        goalSeconds > 0 ? (totalSeconds / goalSeconds).clamp(0.0, 1.0) : 0.0;

    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Today's Progress",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              InkWell(
                onTap: () => context.go('/more/analytics'),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View all',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 8,
                      backgroundColor:
                          AppColors.success.withValues(alpha: 0.16),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.success,
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${h}h ${m}m',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '/ ${settings.dailyGoalMinutes ~/ 60}h ${(settings.dailyGoalMinutes % 60).toString().padLeft(2, '0')}m',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                child: Consumer(
                  builder: (context, ref, _) {
                    final weeklyAsync = ref.watch(weeklySummariesProvider);
                    return weeklyAsync.when(
                      data: (summaries) {
                        final dailySeconds = <DateTime, int>{
                          for (final s in summaries)
                            startOfLocalDay(s.date): s.totalStudySeconds,
                        };
                        final today = startOfLocalDay(DateTime.now());
                        const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(7, (index) {
                            final d = addCalendarDays(today, index - 6);
                            final sec = dailySeconds[d] ?? 0;
                            final heightFactor = goalSeconds > 0
                                ? (sec / goalSeconds).clamp(0.0, 1.0)
                                : 0.0;
                            final isToday = index == 6;

                            final Color barColor;
                            if (sec == 0) {
                              barColor =
                                  AppColors.success.withValues(alpha: 0.12);
                            } else if (heightFactor < 0.25) {
                              barColor =
                                  AppColors.success.withValues(alpha: 0.35);
                            } else if (heightFactor < 0.5) {
                              barColor =
                                  AppColors.success.withValues(alpha: 0.55);
                            } else if (heightFactor < 0.75) {
                              barColor =
                                  AppColors.success.withValues(alpha: 0.75);
                            } else {
                              barColor = AppColors.success;
                            }

                            final weekdayIndex = d.weekday - 1;
                            return _buildMiniBar(
                              context,
                              heightFactor,
                              days[weekdayIndex],
                              barColor,
                              isToday: isToday,
                            );
                          }),
                        );
                      },
                      loading: () => const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBar(
    BuildContext context,
    double heightFactor,
    String label,
    Color color, {
    bool isToday = false,
  }) {
    final visibleHeight =
        heightFactor > 0 ? (60 * heightFactor).clamp(4.0, 60.0) : 4.0;
    return Column(
      children: [
        Container(
          width: 12,
          height: 60,
          alignment: Alignment.bottomCenter,
          child: Container(
            width: 12,
            height: visibleHeight,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            color: isToday
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildNextUpCard(BuildContext context, WidgetRef ref) {
    final recommendationAsync = ref.watch(recommendationProvider);
    return recommendationAsync.when(
      data: (recommendation) {
        if (recommendation == null) {
          return const SizedBox.shrink();
        }
        return _NextUpCard(
          topicId: recommendation.topicId,
          activityName: recommendation.activityName,
          reason: recommendation.reason,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildInfoCard({
    required BuildContext context,
    required String title,
    required String subtitle1,
    required String subtitle2,
    required IconData icon,
    required Color iconColor,
    VoidCallback? onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subtitle1,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle2,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(icon, color: iconColor, size: 24),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentList(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(todaySessionsProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return sessionsAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'No sessions recorded today.',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
          );
        }
        return Column(
          children: items.take(3).map((item) {
            final durationStr = formatStudyDuration(
              item.session.effectiveDurationSeconds(),
            );
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.push(
                '/subjects/${item.subject.id}/topics/${item.topic.id}',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8.0,
                  horizontal: 4.0,
                ),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        item.subject.displayIcon,
                        color: item.subject.displayColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.section.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            item.topic.name,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      item.session.activityType.displayName,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      durationStr,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.success,
                      size: 16,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _NextUpCard extends ConsumerWidget {
  final String topicId;
  final String activityName;
  final String reason;

  const _NextUpCard({
    required this.topicId,
    required this.activityName,
    required this.reason,
  });

  StudyActivityType _resolveActivity() {
    for (final value in StudyActivityType.values) {
      if (value.name == activityName) return value;
    }
    return StudyActivityType.reading;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topic = ref.watch(topicFutureProvider(topicId)).valueOrNull;
    if (topic == null) return const SizedBox.shrink();
    final section =
        ref.watch(sectionFutureProvider(topic.sectionId)).valueOrNull;
    if (section == null) return const SizedBox.shrink();
    final subject =
        ref.watch(subjectFutureProvider(section.subjectId)).valueOrNull;
    if (subject == null) return const SizedBox.shrink();

    final activity = _resolveActivity();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reason,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      topic.name,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        activity.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.menu_book_rounded,
                color: Colors.white.withValues(alpha: 0.5),
                size: 64,
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                StartFocusDialog.show(
                  context,
                  topicId: topic.id,
                  initialActivityType: activity,
                );
              },
              icon: const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.primary,
              ),
              label: const Text(
                'Start Focus',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
