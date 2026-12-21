import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../focus/providers/timer_provider.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../providers/todays_plan_provider.dart';

class TodaysPlanScreen extends ConsumerWidget {
  const TodaysPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(todaysPlanProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's Plan"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: planAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Text(
                "You're all caught up for today!",
                style: TextStyle(
                  fontSize: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final topic = item.topic;
              return Consumer(
                builder: (context, ref, _) {
                  final section = ref
                      .watch(sectionFutureProvider(topic.sectionId))
                      .valueOrNull;
                  if (section == null) return const SizedBox.shrink();
                  final subject = ref
                      .watch(subjectFutureProvider(section.subjectId))
                      .valueOrNull;
                  if (subject == null) return const SizedBox.shrink();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color:
                            Theme.of(context).dividerColor.withValues(alpha: 0.25),
                      ),
                    ),
                    elevation: 0,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push(
                        '/subjects/${subject.id}/topics/${topic.id}',
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: subject.displayColor
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                subject.displayIcon,
                                color: subject.displayColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    topic.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${subject.name} • ${section.name}${item.isDueReview ? ' • Review due' : ''}',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: item.isDueReview
                                  ? 'Start review'
                                  : 'Start focus',
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                              onPressed: () {
                                final timerState = ref.read(timerProvider);
                                if (timerState.hasSession &&
                                    timerState.currentSession?.topicId ==
                                        topic.id) {
                                  context.push('/focus');
                                } else {
                                  StartFocusDialog.show(
                                    context,
                                    topicId: topic.id,
                                    initialActivityType: item.isDueReview
                                        ? StudyActivityType.revision
                                        : StudyActivityType.reading,
                                  );
                                }
                              },
                              style: IconButton.styleFrom(
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.12),
                                padding: const EdgeInsets.all(12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Could not load today\'s plan. Please try again.'),
        ),
      ),
    );
  }
}
