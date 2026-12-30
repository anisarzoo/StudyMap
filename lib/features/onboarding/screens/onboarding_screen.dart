import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../settings/providers/settings_provider.dart';

class _StarterTemplate {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<(String name, int colorIndex, String icon, Map<String, List<String>> sections)> subjects;

  const _StarterTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.subjects,
  });
}

const _templates = [
  _StarterTemplate(
    id: 'stem',
    title: 'STEM Foundations',
    subtitle: 'Physics and Mathematics starter sections',
    icon: Icons.science_outlined,
    color: AppColors.subjectPhysics,
    subjects: [
      (
        'Physics',
        0,
        'science',
        {
          'Mechanics': ['Kinematics', 'Laws of Motion', 'Work, Energy & Power'],
          'Electromagnetism': ['Electric Field', 'Current Electricity'],
        },
      ),
      (
        'Mathematics',
        3,
        'calculate',
        {
          'Calculus': ['Limits & Continuity', 'Derivatives', 'Integration'],
        },
      ),
    ],
  ),
  _StarterTemplate(
    id: 'cs',
    title: 'Computer Science',
    subtitle: 'Algorithms and Operating Systems',
    icon: Icons.computer_rounded,
    color: AppColors.info,
    subjects: [
      (
        'Algorithms',
        5,
        'computer',
        {
          'Core Structures': ['Arrays & Hashing', 'Trees & Graphs'],
          'Problem Solving': ['Dynamic Programming', 'Greedy Methods'],
        },
      ),
      (
        'Systems',
        7,
        'computer',
        {
          'Operating Systems': ['Processes & Threads', 'Memory Management'],
        },
      ),
    ],
  ),
  _StarterTemplate(
    id: 'blank',
    title: 'Start Blank',
    subtitle: 'Build your own hierarchy from scratch',
    icon: Icons.add_rounded,
    color: AppColors.primary,
    subjects: [],
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _dailyGoalMinutes = 120;
  String _selectedTemplateId = 'stem';
  bool _isFinishing = false;

  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);

    try {
      await ref
          .read(settingsProvider.notifier)
          .updateDailyGoalMinutes(_dailyGoalMinutes);

      final template =
          _templates.firstWhere((t) => t.id == _selectedTemplateId);
      if (template.subjects.isNotEmpty) {
        final subjectRepo = ref.read(subjectRepositoryProvider);
        final sectionRepo = ref.read(sectionRepositoryProvider);
        final topicRepo = ref.read(topicRepositoryProvider);

        for (final subDef in template.subjects) {
          final sub = await subjectRepo.createSubject(
            name: subDef.$1,
            colorIndex: subDef.$2,
            iconName: subDef.$3,
          );
          for (final entry in subDef.$4.entries) {
            final sec = await sectionRepo.createSection(
              subjectId: sub.id,
              name: entry.key,
            );
            for (final topicName in entry.value) {
              await topicRepo.createTopic(
                sectionId: sec.id,
                name: topicName,
              );
            }
          }
        }
      }

      await ref.read(settingsProvider.notifier).completeOnboarding();
      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not finish setup. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isFinishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const goalOptions = [30, 60, 120, 180, 240];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 48,
                          height: 48,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Set up StudyMap',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pick a daily study target and an optional starting structure.',
                        style: TextStyle(
                          fontSize: 14.5,
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const AppSectionLabel('Daily Goal'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: goalOptions.map((mins) {
                          final selected = _dailyGoalMinutes == mins;
                          final label =
                              mins >= 60 ? '${mins ~/ 60}h' : '${mins}m';
                          return ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setState(() => _dailyGoalMinutes = mins),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 28),
                      const AppSectionLabel('Starting Map'),
                      ..._templates.map((t) {
                        final selected = _selectedTemplateId == t.id;
                        return AppCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          color: selected
                              ? scheme.primary.withValues(alpha: 0.06)
                              : scheme.surface,
                          borderColor: selected
                              ? scheme.primary
                              : scheme.outlineVariant,
                          onTap: () =>
                              setState(() => _selectedTemplateId = t.id),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  t.icon,
                                  size: 20,
                                  color: selected
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      t.subtitle,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: scheme.primary,
                                  size: 20,
                                ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isFinishing ? null : _finish,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: _isFinishing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimary,
                          ),
                        )
                      : const Text('Get Started'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
