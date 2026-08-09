import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../providers/todays_plan_provider.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../focus/screens/start_focus_dialog.dart';
import '../../focus/providers/timer_provider.dart';

class TodaysPlanScreen extends ConsumerWidget {
  const TodaysPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(todaysPlanProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Today\'s Plan'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: planAsync.when(
        data: (topics) {
          if (topics.isEmpty) {
            return const Center(
              child: Text(
                'You\'re all caught up for today!',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: topics.length,
            itemBuilder: (context, index) {
              final topic = topics[index];
              return Consumer(
                builder: (context, ref, _) {
                  final sectionAsync = ref.watch(sectionFutureProvider(topic.sectionId));
                  return sectionAsync.when(
                    data: (section) {
                      if (section == null) return const SizedBox.shrink();
                      final subjectAsync = ref.watch(subjectFutureProvider(section.subjectId));
                      
                      return subjectAsync.when(
                        data: (subject) {
                          if (subject == null) return const SizedBox.shrink();
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            elevation: 0,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: subject.displayColor.withValues(alpha: 0.1),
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
                                          '${subject.name} • ${section.name}',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.play_arrow_rounded, color: AppColors.primary, size: 28),
                                    onPressed: () {
                                      final timerState = ref.read(timerProvider);
                                      if (timerState.hasSession && timerState.currentSession?.topicId == topic.id) {
                                        // Resume existing session for this topic
                                        context.push('/focus');
                                      } else {
                                        // Start focus session
                                        StartFocusDialog.show(
                                          context,
                                          topicId: topic.id,
                                          initialActivityType: StudyActivityType.reading,
                                        );
                                      }
                                    },
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                      padding: const EdgeInsets.all(12),
                                    ),
                                  ),
                                ],
                              ),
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
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
