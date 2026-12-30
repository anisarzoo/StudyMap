import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';

String formatReviewRelativeDate(DateTime? date) {
  if (date == null) return 'Not scheduled';
  final diff = calendarDaysBetween(DateTime.now(), date);
  if (diff == -1) return 'Yesterday';
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff > 1) return 'In $diff days';
  return '${diff.abs()} days ago';
}

class TopicActivityBar extends StatelessWidget {
  final String label;
  final String time;
  final double fraction;
  final Color color;

  const TopicActivityBar({
    super.key,
    required this.label,
    required this.time,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              Text(
                time,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              backgroundColor: scheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 5,
            ),
          ),
        ],
      ),
    );
  }
}

Color colorForActivity(String name) {
  switch (name) {
    case 'reading':
      return AppColors.info;
    case 'writing':
      return AppColors.subjectPhysics;
    case 'problemSolving':
      return AppColors.warning;
    case 'flashcards':
      return AppColors.success;
    case 'revision':
      return AppColors.primary;
    default:
      return const Color(0xFF64748B);
  }
}
