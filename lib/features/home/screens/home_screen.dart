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
import '../../../shared/widgets/app_ui.dart';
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

    final scheme = Theme.of(context).colorScheme;
    final settings = ref.watch(settingsProvider);
    final recommendation = ref.watch(recommendationProvider).valueOrNull;
    final dueReviewsCount = ref.watch(dueReviewsCountProvider).valueOrNull ?? 0;
    final dueCardsCount = ref.watch(dueFlashcardsCountProvider).valueOrNull ?? 0;
    final summary = ref.watch(todaySummaryProvider).valueOrNull;
    final goalMet = (summary?.totalStudySeconds ?? 0) >=
        settings.dailyGoalMinutes * 60;

    final subtitle = goalMet
        ? 'Daily study goal reached.'
        : (dueReviewsCount > 0
            ? '${pluralize(dueReviewsCount, 'review')} due today'
            : (dueCardsCount > 0
                ? '${pluralize(dueCardsCount, 'flashcard')} ready to recall'
                : 'Quiet slate — pick a topic to begin.'));

    // Avoid showing the exact same topic twice when Quick Start matches Next Up.
    final showQuickStart = settings.lastTopicId != null &&
        settings.lastTopicId != recommendation?.topicId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
            onPressed: () => context.push('/search'),
          ),
          Consumer(
            builder: (context, ref, child) {
              final unreadCount =
                  ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
              return IconButton(
                tooltip: 'Notifications',
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none_rounded),
                    if (unreadCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 7,
                          height: 7,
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
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            _buildNextUpCard(context, ref),
            if (showQuickStart) ...[
              const SizedBox(height: 12),
              _buildQuickStartRow(context, ref, settings.lastTopicId!),
            ],
            const SizedBox(height: 16),
            _buildProgressCard(context, ref),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final topicsCount =
                          ref.watch(dueReviewsCountProvider).value ?? 0;
                      final cardsCount =
                          ref.watch(dueFlashcardsCountProvider).value ?? 0;
                      return _buildQueueCard(
                        context: context,
                        label: 'Reviews Due',
                        count: '$topicsCount',
                        meta: '${pluralize(cardsCount, 'card')} due',
                        onTap: () => context.go('/reviews'),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final planAsync = ref.watch(todaysPlanProvider);
                      final count = planAsync.value?.length ?? 0;
                      return _buildQueueCard(
                        context: context,
                        label: "Today's Plan",
                        count: '$count',
                        meta: count > 0 ? 'queued topics' : 'all caught up',
                        onTap: () => context.push('/home/todays-plan'),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            AppSectionLabel(
              'Recently Studied',
              actionLabel: 'View all',
              onAction: () => context.push('/home/recent-sessions'),
            ),
            _buildRecentList(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStartRow(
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
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => _quickStart(
        context,
        ref,
        lastTopicId,
        activity,
        settings.lastDurationSeconds,
      ),
      child: Row(
        children: [
          Icon(Icons.history_rounded, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Resume last setup',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${topic.name} · ${activity.displayName} · $durationLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.play_arrow_rounded, color: scheme.primary, size: 22),
        ],
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(todaySummaryProvider);
    final settings = ref.watch(settingsProvider);
    final totalSeconds = summaryAsync.value?.totalStudySeconds ?? 0;
    final goalSeconds = settings.dailyGoalMinutes * 60;
    final scheme = Theme.of(context).colorScheme;

    final progress =
        goalSeconds > 0 ? (totalSeconds / goalSeconds).clamp(0.0, 1.0) : 0.0;
    final isMet = progress >= 1.0;
    final ringColor = isMet ? AppColors.success : scheme.primary;

    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final goalH = settings.dailyGoalMinutes ~/ 60;
    final goalM = settings.dailyGoalMinutes % 60;
    final goalLabel = goalH > 0
        ? (goalM > 0 ? '${goalH}h ${goalM}m' : '${goalH}h')
        : '${goalM}m';

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Today's Progress",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
              InkWell(
                onTap: () => context.go('/more/analytics'),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    'Analytics',
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                width: 78,
                height: 78,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 6.5,
                      strokeCap: StrokeCap.round,
                      backgroundColor: scheme.surfaceContainerHigh,
                      valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            h > 0 ? '${h}h ${m}m' : '${m}m',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            'of $goalLabel',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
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

                            final barColor = sec == 0
                                ? scheme.surfaceContainerHigh
                                : (heightFactor >= 1.0
                                    ? AppColors.success
                                    : scheme.primary.withValues(
                                        alpha:
                                            (0.35 + heightFactor * 0.65).clamp(
                                          0.35,
                                          1.0,
                                        ),
                                      ));

                            return _buildMiniBar(
                              context,
                              heightFactor,
                              days[d.weekday - 1],
                              barColor,
                              isToday: isToday,
                            );
                          }),
                        );
                      },
                      loading: () => const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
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
    final scheme = Theme.of(context).colorScheme;
    final visibleHeight =
        heightFactor > 0 ? (54 * heightFactor).clamp(5.0, 54.0) : 4.0;
    return Column(
      children: [
        Container(
          width: 11,
          height: 54,
          alignment: Alignment.bottomCenter,
          child: Container(
            width: 11,
            height: visibleHeight,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3.5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? scheme.onSurface : scheme.onSurfaceVariant,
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
          return AppCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Start studying',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add a subject and topic to get daily focus suggestions.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () => context.go('/subjects'),
                  child: const Text('Subjects'),
                ),
              ],
            ),
          );
        }
        return _NextUpCard(
          topicId: recommendation.topicId,
          activityName: recommendation.activityName,
          reason: recommendation.reason,
        );
      },
      loading: () => const SizedBox(height: 110),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildQueueCard({
    required BuildContext context,
    required String label,
    required String count,
    required String meta,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            count,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            meta,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentList(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(todaySessionsProvider);
    final scheme = Theme.of(context).colorScheme;
    return sessionsAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Center(
              child: Text(
                'No sessions logged yet today.',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
              ),
            ),
          );
        }
        return AppListGroup(
          dividerIndent: 44,
          children: items.take(3).map((item) {
            final durationStr = formatStudyDuration(
              item.session.effectiveDurationSeconds(),
            );
            return InkWell(
              onTap: () => context.push(
                '/subjects/${item.subject.id}/topics/${item.topic.id}',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: item.subject.displayColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.topic.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.subject.name} · ${item.session.activityType.displayName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      durationStr,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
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
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(18),
      borderColor: scheme.primary.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: subject.displayColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reason.toUpperCase(),
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: 11,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppStatusPill(
                label: activity.displayName,
                color: scheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            topic.name,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${subject.name} · ${section.name}',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                StartFocusDialog.show(
                  context,
                  topicId: topic.id,
                  initialActivityType: activity,
                );
              },
              icon: const Icon(Icons.play_arrow_rounded, size: 19),
              label: const Text('Start Focus'),
            ),
          ),
        ],
      ),
    );
  }
}
