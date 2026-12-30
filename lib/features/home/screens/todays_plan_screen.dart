import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../data/models/subject.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../focus/providers/timer_provider.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../providers/todays_plan_provider.dart';

class TodaysPlanScreen extends ConsumerWidget {
  const TodaysPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(todaysPlanProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text("Today's Plan")),
      body: planAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.check_circle_outline_rounded,
              title: 'All caught up',
              message: 'No topics or reviews are queued for today.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                onTap: () => context.push(
                  '/subjects/${item.subject.id}/topics/${item.topic.id}',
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
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.topic.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.subject.name} · ${item.section.name}${item.isDueReview ? ' · Review due' : ''}',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip:
                          item.isDueReview ? 'Start review' : 'Start focus',
                      icon: Icon(
                        Icons.play_arrow_rounded,
                        color: scheme.primary,
                        size: 22,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: scheme.primary.withValues(alpha: 0.1),
                      ),
                      onPressed: () {
                        final timerState = ref.read(timerProvider);
                        if (timerState.hasSession &&
                            timerState.currentSession?.topicId ==
                                item.topic.id) {
                          context.push('/focus');
                        } else {
                          StartFocusDialog.show(
                            context,
                            topicId: item.topic.id,
                            initialActivityType: item.isDueReview
                                ? StudyActivityType.revision
                                : StudyActivityType.reading,
                          );
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load plan',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }
}
