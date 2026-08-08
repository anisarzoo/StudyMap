import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/study_progress_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../data/repositories/daily_summary_repository.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _formatHours(int seconds) {
    if (seconds == 0) return '0h 0m';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(todaySummaryProvider);
    final summary = summaryAsync.value;
    final totalSeconds = summary?.totalStudySeconds ?? 0;
    
    // Daily goal hardcoded to 5 hours (18000 seconds) for now
    const dailyGoalSeconds = 5 * 3600; 
    final progress = (totalSeconds / dailyGoalSeconds).clamp(0.0, 1.0);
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
              Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Physics', style: Theme.of(context).textTheme.labelMedium),
                      const SizedBox(height: 4),
                      Text('Kinematics', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text('Problem Solving', style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: PrimaryButton(
                          text: 'Start Focus',
                          onPressed: () {
                            context.go('/focus');
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
