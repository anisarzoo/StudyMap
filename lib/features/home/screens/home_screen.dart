import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/study_progress_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/models/study_session.dart';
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
    return '${m}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(todaySummaryProvider);
    final totalSeconds = summaryAsync.value?.totalStudySeconds ?? 0;
    
    // Daily goal hardcoded to 5 hours (18000 seconds) for now
    const dailyGoalSeconds = 5 * 3600; 
    final progress = (totalSeconds / dailyGoalSeconds).clamp(0.0, 1.0);

    final nextUpAsync = ref.watch(nextUpSessionProvider);
    final dueReviewsAsync = ref.watch(dueReviewsCountProvider);
    final dueFlashcardsAsync = ref.watch(dueFlashcardsCountProvider);
    final todaySessionsAsync = ref.watch(todaySessionsProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning 👋',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 24),
              const Text('Today\'s Progress'),
              const SizedBox(height: 8),
              StudyProgressBar(progress: progress),
              const SizedBox(height: 4),
              Text('${_formatHours(totalSeconds)} / 5h'),
              
              const SizedBox(height: 32),
              Text(
                'NEXT UP',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.5),
              ),
              const Divider(),
              nextUpAsync.when(
                data: (session) => session == null 
                    ? _buildEmptyNextUp(context)
                    : _buildNextUpCard(context, ref, session),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, stack) => const Text('Failed to load next up.'),
              ),
              
              const SizedBox(height: 32),
              Text(
                'REVIEWS DUE',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.5),
              ),
              const Divider(),
              _buildReviewsCard(
                context, 
                topicsCount: dueReviewsAsync.value ?? 0, 
                flashcardsCount: dueFlashcardsAsync.value ?? 0,
              ),

              const SizedBox(height: 32),
              Text(
                'TODAY',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.5),
              ),
              const Divider(),
              todaySessionsAsync.when(
                data: (sessions) => sessions.isEmpty
                    ? const Text('No sessions completed today.')
                    : Column(
                        children: sessions.map((s) => _buildTodaySessionTile(context, ref, s)).toList(),
                      ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, stack) => const Text('Failed to load today\'s sessions.'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyNextUp(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ready to learn something new?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                text: 'Browse Subjects',
                onPressed: () {
                  context.go('/subjects');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextUpCard(BuildContext context, WidgetRef ref, StudySession session) {
    final subjectAsync = ref.watch(subjectFutureProvider(session.subjectId));
    final topicAsync = ref.watch(topicFutureProvider(session.topicId));

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            subjectAsync.when(
              data: (s) => Text(s?.name ?? '', style: Theme.of(context).textTheme.labelMedium),
              loading: () => const Text('Loading...'),
              error: (_, stack) => const SizedBox(),
            ),
            const SizedBox(height: 4),
            topicAsync.when(
              data: (t) => Text(t?.name ?? 'Unknown Topic', style: Theme.of(context).textTheme.titleLarge),
              loading: () => const Text('Loading...'),
              error: (_, stack) => const SizedBox(),
            ),
            const SizedBox(height: 4),
            Text(session.activityType.name.toUpperCase(), style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                text: 'Start Focus',
                onPressed: () {
                  StartFocusDialog.show(
                    context, 
                    session.topicId,
                    initialActivityType: session.activityType,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsCard(BuildContext context, {required int topicsCount, required int flashcardsCount}) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.school),
        title: Text('$topicsCount topics'),
        subtitle: Text('$flashcardsCount flashcards'),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          context.go('/reviews');
        },
      ),
    );
  }

  Widget _buildTodaySessionTile(BuildContext context, WidgetRef ref, StudySession session) {
    final topicAsync = ref.watch(topicFutureProvider(session.topicId));
    final duration = session.endedAt != null ? session.endedAt!.difference(session.startedAt).inSeconds : 0;
    
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.check_circle, color: Colors.green),
      title: topicAsync.when(
        data: (t) => Text('${t?.name ?? 'Topic'} — ${session.activityType.name}'),
        loading: () => const Text('Loading...'),
        error: (_, stack) => const Text('Error'),
      ),
      trailing: Text(_formatDuration(duration)),
    );
  }
}
