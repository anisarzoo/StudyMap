import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/models/study_session.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../providers/home_providers.dart';
import '../../focus/screens/start_focus_dialog.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _formatHours(int seconds) {
    if (seconds == 0) return '0h 0m';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return '${h}h ${m}m';
  }

  String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final m = seconds ~/ 60;
    final h = m ~/ 60;
    if (h > 0) return '${h}h ${m % 60}m';
    return '${m}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(todaySummaryProvider);
    final totalSeconds = summaryAsync.value?.totalStudySeconds ?? 0;
    const dailyGoalSeconds = 5 * 3600; 
    final progress = (totalSeconds / dailyGoalSeconds).clamp(0.0, 1.0);

    final nextUpAsync = ref.watch(nextUpSessionProvider);
    final dueReviewsAsync = ref.watch(dueReviewsCountProvider);
    final dueFlashcardsAsync = ref.watch(dueFlashcardsCountProvider);
    final todaySessionsAsync = ref.watch(todaySessionsProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.black87),
          onPressed: () {},
        ),
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.notifications_outlined, color: Colors.black87),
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
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              'Good morning 👋',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Stay focused. Great things take time.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Today's Progress Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Today's Progress",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                TextButton(
                  onPressed: () => context.go('/analytics'),
                  child: Text('View all', style: TextStyle(color: AppColors.primary)),
                ),
              ],
            ),
            
            // Progress Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 80,
                        height: 80,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: Colors.grey.shade100,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade400),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatHours(totalSeconds).replaceAll(' ', ''),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Text(
                            '/ 5h',
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),
                  // Mock Bar Chart
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (index) {
                        final heights = [30.0, 45.0, 20.0, 60.0, 40.0, 0.0, 0.0];
                        final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                        final isToday = index == 3;
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: heights[index] > 0 ? heights[index] : 4,
                              decoration: BoxDecoration(
                                color: isToday ? Colors.green.shade400 : Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              labels[index],
                              style: TextStyle(
                                fontSize: 10,
                                color: isToday ? Colors.black87 : Colors.grey.shade400,
                                fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Next Up Card
            nextUpAsync.when(
              data: (session) => session == null 
                  ? _buildEmptyNextUp(context)
                  : _buildNextUpCard(context, ref, session),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, stack) => const Text('Failed to load next up.'),
            ),
            
            const SizedBox(height: 24),
            
            // Summary Cards Row
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    context,
                    title: 'Reviews Due',
                    val1: '${dueReviewsAsync.value ?? 0} topics',
                    val2: '${dueFlashcardsAsync.value ?? 0} flashcards',
                    icon: Icons.fact_check_outlined,
                    iconColor: Colors.purple.shade300,
                    onTap: () => context.go('/reviews'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSummaryCard(
                    context,
                    title: "Today's Plan",
                    val1: '3 tasks',
                    val2: '2 remaining',
                    icon: Icons.list_alt_rounded,
                    iconColor: Colors.green.shade400,
                    onTap: () {},
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Recently Studied Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Recently Studied",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                TextButton(
                  onPressed: () {},
                  child: Text('View all', style: TextStyle(color: AppColors.primary)),
                ),
              ],
            ),
            
            // Recently Studied List
            todaySessionsAsync.when(
              data: (sessions) => sessions.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text('No sessions completed today.', style: TextStyle(color: Colors.grey.shade600)),
                    )
                  : Column(
                      children: sessions.map((s) => _buildTodaySessionTile(context, ref, s)).toList(),
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, stack) => const Text('Failed to load today\'s sessions.'),
            ),
            
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyNextUp(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('NEXT UP', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Ready to learn?', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => context.go('/subjects'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Browse Subjects', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildNextUpCard(BuildContext context, WidgetRef ref, StudySession session) {
    final subjectAsync = ref.watch(subjectFutureProvider(session.subjectId));
    final topicAsync = ref.watch(topicFutureProvider(session.topicId));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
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
          const Text('NEXT UP', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          subjectAsync.when(
            data: (s) => Text(s?.name ?? 'Subject', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            loading: () => const SizedBox(height: 24),
            error: (_, stack) => const SizedBox(),
          ),
          topicAsync.when(
            data: (t) => Text(t?.name ?? 'Topic', style: const TextStyle(color: Colors.white, fontSize: 14)),
            loading: () => const SizedBox(height: 16),
            error: (_, stack) => const SizedBox(),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              session.activityType.name,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              StartFocusDialog.show(
                context, 
                session.topicId,
                initialActivityType: session.activityType,
              );
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Focus'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, {
    required String title,
    required String val1,
    required String val2,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Text(val1, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 2),
            Text(val2, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodaySessionTile(BuildContext context, WidgetRef ref, StudySession session) {
    final subjectAsync = ref.watch(subjectFutureProvider(session.subjectId));
    final topicAsync = ref.watch(topicFutureProvider(session.topicId));
    final duration = session.endedAt != null ? session.endedAt!.difference(session.startedAt).inSeconds : 0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.purple.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.science, color: Colors.purple.shade300, size: 20), // Placeholder icon
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                subjectAsync.when(
                  data: (s) => Text(s?.name ?? 'Subject', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  loading: () => const Text('...', style: TextStyle(fontSize: 12)),
                  error: (_, stack) => const Text('', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(height: 2),
                topicAsync.when(
                  data: (t) => Text(t?.name ?? 'Topic', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  loading: () => const Text('...', style: TextStyle(fontSize: 12)),
                  error: (_, stack) => const Text('', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          Text(
            session.activityType.name,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
          const SizedBox(width: 16),
          Text(
            _formatDuration(duration),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(width: 16),
          const Icon(Icons.check_circle, color: Colors.green, size: 20),
        ],
      ),
    );
  }
}
