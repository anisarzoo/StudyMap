import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/study_activity_type.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/study_session.dart';
import '../../../data/models/subject.dart';
import '../../../shared/widgets/app_ui.dart';
import '../providers/home_providers.dart';

class RecentSessionsScreen extends ConsumerWidget {
  const RecentSessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentAsync = ref.watch(recentSessionsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Recently Studied')),
      body: recentAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.history_rounded,
              title: 'No sessions yet',
              message: 'Completed focus sessions will appear here.',
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: AppListGroup(
              dividerIndent: 40,
              children: items.map((item) {
                final durationStr = formatStudyDuration(
                  item.session.effectiveDurationSeconds(),
                );
                final dateStr =
                    DateFormat.yMMMd().format(item.session.startedAt.toLocal());

                return InkWell(
                  onTap: () => context.push(
                    '/subjects/${item.subject.id}/topics/${item.topic.id}',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.subject.name} · ${item.section.name}',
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              durationStr,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.session.activityType.displayName} · $dateStr',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load history',
          message: 'Please try again in a moment.',
        ),
      ),
    );
  }
}
