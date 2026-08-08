import 'package:flutter/material.dart';
import 'package:studymap/app/theme/app_colors.dart';

class StudyProgressBar extends StatelessWidget {
  final double progress; // 0.0 to 1.0

  const StudyProgressBar({
    super.key,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 8,
        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
        valueColor: AlwaysStoppedAnimation<Color>(
          progress >= 1.0 ? AppColors.success : AppColors.primary,
        ),
      ),
    );
  }
}
