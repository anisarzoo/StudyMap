import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../../../data/models/subject.dart';
import '../providers/home_providers.dart';
import '../providers/todays_plan_provider.dart';
import '../providers/notification_providers.dart';
import '../../auth/services/auth_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../../focus/screens/start_focus_dialog.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final rawName = user?.robustDisplayName;
    final userName = (rawName == null || rawName.trim().isEmpty) ? 'Guest' : rawName;
    final firstName = userName.split(' ').first;

    final hour = DateTime.now().hour;
    String greeting = 'Good morning, $firstName 👋';
    if (hour >= 12 && hour < 17) {
      greeting = 'Good afternoon, $firstName 👋';
    } else if (hour >= 17) {
      greeting = 'Good evening, $firstName 👋';
    }

    return Scaffold(
      
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.search, ),
          onPressed: () {
            context.push('/search');
          },
        ),
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final unreadCount = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
              return IconButton(
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications_outlined, ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 2,
                        top: 2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () {
                  context.go('/home/notifications');
                },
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
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500, ),
              ),
              const SizedBox(height: 4),
              Text(
                'Stay focused. Great things take time.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
              const SizedBox(height: 24),
              
              _buildProgressCard(context, ref),
              const SizedBox(height: 16),
              _buildNextUpCard(context, ref),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) {
                        final topicsCount = ref.watch(dueReviewsCountProvider).value ?? 0;
                        final cardsCount = ref.watch(dueFlashcardsCountProvider).value ?? 0;
                        return _buildInfoCard(
                          context: context,
                          title: 'Reviews Due',
                          subtitle1: '$topicsCount topics',
                          subtitle2: '$cardsCount flashcards',
                          icon: Icons.checklist_rtl_rounded,
                          iconColor: Colors.purple.shade400,
                          onTap: () => context.go('/reviews'),
                        );
                      }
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
                          title: 'Today\'s Plan',
                          subtitle1: count > 0 ? '$count items' : 'All caught up!',
                          subtitle2: 'to study',
                          icon: Icons.format_list_bulleted_rounded,
                          iconColor: Colors.green.shade400,
                          onTap: () => context.push('/home/todays-plan'),
                        );
                      }
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Recently Studied', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  GestureDetector(
                    onTap: () => context.push('/home/recent-sessions'),
                    child: Text('View all', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildRecentList(ref),
              const SizedBox(height: 32),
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
    
    // Prevent division by zero
    final progress = goalSeconds > 0 
        ? (totalSeconds / goalSeconds).clamp(0.0, 1.0)
        : 0.0;
    
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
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
              const Text('Today\'s Progress', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              GestureDetector(
                onTap: () => context.go('/more/analytics'),
                child: Text('View all', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold)),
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
                      backgroundColor: Colors.green.shade50,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade400),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${h}h ${m}m', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('/ ${settings.dailyGoalMinutes ~/ 60}h ${(settings.dailyGoalMinutes % 60).toString().padLeft(2, '0')}m', style: TextStyle(color: Colors.grey.shade500, fontSize: 9)),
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
                        // Create a map of date (yyyy-MM-dd) to seconds for easy lookup
                        final Map<String, int> dailySeconds = {};
                        for (final s in summaries) {
                          final dateStr = '${s.date.year}-${s.date.month.toString().padLeft(2, '0')}-${s.date.day.toString().padLeft(2, '0')}';
                          dailySeconds[dateStr] = s.totalStudySeconds;
                        }

                        final now = DateTime.now();
                        final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                        
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(7, (index) {
                            // index 0 is 6 days ago, index 6 is today
                            final d = now.subtract(Duration(days: 6 - index));
                            final dateStr = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                            final sec = dailySeconds[dateStr] ?? 0;
                            
                            // Max visual height is 5 hours
                            final heightFactor = (sec / goalSeconds).clamp(0.0, 1.0);
                            final isToday = index == 6;
                            
                            // Color intensity based on progress
                            Color barColor;
                            if (sec == 0) {
                              barColor = Colors.green.shade50;
                            } else if (heightFactor < 0.25) {
                              barColor = Colors.green.shade200;
                            } else if (heightFactor < 0.5) {
                              barColor = Colors.green.shade300;
                            } else if (heightFactor < 0.75) {
                              barColor = Colors.green.shade400;
                            } else {
                              barColor = Colors.green.shade500;
                            }
                            
                            // Use weekday character
                            final weekdayIndex = d.weekday - 1; // 1 (Mon) -> 0
                            
                            return _buildMiniBar(context, heightFactor, days[weekdayIndex], barColor, isToday: isToday);
                          }),
                        );
                      },
                      loading: () => const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator())),
                      error: (err, stack) => const SizedBox.shrink(),
                    );
                  }
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBar(BuildContext context, double heightFactor, String label, Color color, {bool isToday = false}) {
    return Column(
      children: [
        Container(
          width: 12,
          height: 60,
          alignment: Alignment.bottomCenter,
          child: Container(
            width: 12,
            height: 60 * heightFactor,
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
            color: isToday ? Theme.of(context).colorScheme.onSurface : Colors.grey.shade500,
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
      error: (_, stack) => const SizedBox.shrink(),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subtitle1, style: TextStyle(color: Colors.grey.shade700, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(subtitle2, style: TextStyle(color: Colors.grey.shade700, fontSize: 11)),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(icon, color: iconColor, size: 24),
              ),
            ],
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentList(WidgetRef ref) {
    final sessionsAsync = ref.watch(todaySessionsProvider);
    return sessionsAsync.when(
      data: (sessions) {
        if (sessions.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('No sessions recorded today.', style: TextStyle(color: Colors.grey.shade500)),
            ),
          );
        }
        return Column(
          children: sessions.take(3).map((session) {
            final duration = session.endedAt != null 
              ? session.endedAt!.difference(session.startedAt).inMinutes
              : 0;
            return Consumer(
              builder: (context, ref, _) {
                final topicAsync = ref.watch(topicFutureProvider(session.topicId));
                return topicAsync.when(
                  data: (t) {
                    if (t == null) return const SizedBox.shrink();
                    final sectionAsync = ref.watch(sectionFutureProvider(t.sectionId));
                    return sectionAsync.when(
                      data: (s) {
                        if (s == null) return const SizedBox.shrink();
                        final subjectAsync = ref.watch(subjectFutureProvider(s.subjectId));
                        return subjectAsync.when(
                          data: (subject) {
                            if (subject == null) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Icon(subject.displayIcon, color: subject.displayColor, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        Text(
                                          t.name,
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    session.activityType.name,
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                  ),
                                  const SizedBox(width: 16),
                                  Text(
                                    '${duration}m',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                  const SizedBox(width: 12),
                                  Icon(Icons.check_circle, color: Colors.green.shade400, size: 16),
                                ],
                              ),
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (e, st) => const SizedBox.shrink(),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (e, st) => const SizedBox.shrink(),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (e, st) => const SizedBox.shrink(),
                );
              },
            );
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, stack) => const SizedBox.shrink(),
    );
  }
}

class _NextUpCard extends ConsumerWidget {
  final String topicId;
  final String activityName;
  final String reason;

  const _NextUpCard({required this.topicId, required this.activityName, required this.reason});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicAsync = ref.watch(topicFutureProvider(topicId));
    
    return topicAsync.when(
      data: (topic) {
        if (topic == null) return const SizedBox.shrink();
        final sectionAsync = ref.watch(sectionFutureProvider(topic.sectionId));
        
        return sectionAsync.when(
          data: (section) {
            if (section == null) return const SizedBox.shrink();
            final subjectAsync = ref.watch(subjectFutureProvider(section.subjectId));
            
            return subjectAsync.when(
              data: (subject) {
                if (subject == null) return const SizedBox.shrink();
                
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
                        style: const TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold),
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
                                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  topic.name,
                                  style: const TextStyle(color: Colors.white, fontSize: 14),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    activityName,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.menu_book_rounded, color: Colors.white.withValues(alpha: 0.5), size: 64),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            StartFocusDialog.show(context, topicId: topic.id);
                          },
                          icon: const Icon(Icons.play_arrow_rounded, color: AppColors.primary),
                          label: const Text('Start Focus', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, stack) => const SizedBox.shrink(),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, stack) => const SizedBox.shrink(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, stack) => const SizedBox.shrink(),
    );
  }
}
