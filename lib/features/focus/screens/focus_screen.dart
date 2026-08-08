import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/timer_provider.dart';
import '../../../data/repositories/topic_repository.dart';
import 'package:go_router/go_router.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  String _formatTime(int seconds) {
    if (seconds < 0) seconds = 0;
    final m = (seconds / 60).floor().toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(timerProvider);
    final timerNotifier = ref.read(timerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (timerState.hasSession)
              Consumer(
                builder: (context, ref, child) {
                  final topicId = timerState.currentSession!.topicId;
                  final topicAsync = ref.watch(topicFutureProvider(topicId));
                  return topicAsync.when(
                    data: (topic) => Text(
                      topic?.name ?? 'Unknown Topic',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (_, stack) => const Text('Error loading topic'),
                  );
                },
              )
            else
              Text(
                'No Active Session',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            if (timerState.hasSession)
              Text(
                timerState.currentSession!.activityType.name.toUpperCase(),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey),
              ),
            const SizedBox(height: 32),
            Builder(
              builder: (context) {
                int displaySeconds = timerState.elapsedSeconds;
                if (timerState.hasSession && timerState.currentSession!.targetDurationSeconds != null) {
                  displaySeconds = timerState.currentSession!.targetDurationSeconds! - displaySeconds;
                }
                return Text(
                  _formatTime(displaySeconds),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                );
              }
            ),
            const SizedBox(height: 64),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!timerState.isRunning)
                  ElevatedButton(
                    onPressed: timerState.hasSession ? () => timerNotifier.resume() : null,
                    child: const Text('Resume'),
                  )
                else
                  ElevatedButton(
                    onPressed: () => timerNotifier.pause(),
                    child: const Text('Pause'),
                  ),
                const SizedBox(width: 16),
                OutlinedButton(
                  onPressed: timerState.elapsedSeconds > 0
                      ? () {
                          timerNotifier.stop();
                          context.go('/home');
                        }
                      : null,
                  child: const Text('Finish'),
                ),
                const SizedBox(width: 16),
                TextButton(
                  onPressed: () {
                    timerNotifier.cancel();
                    context.go('/home');
                  },
                  child: const Text('Cancel', style: TextStyle(color: Colors.red)),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}
