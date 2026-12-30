import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/topic_repository.dart';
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
    subtitle: 'Physics, Mathematics & Chemistry starter map',
    icon: Icons.science_rounded,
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
    subtitle: 'Data Structures, Algorithms & Systems',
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
    subtitle: 'Create your own study map from scratch',
    icon: Icons.add_box_outlined,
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
    final colorScheme = Theme.of(context).colorScheme;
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
                      Image.asset('assets/images/logo.png', width: 56, height: 56),
                      const SizedBox(height: 20),
                      const Text(
                        'Welcome to StudyMap',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your personal learning operating system — connected subjects, focused timers, flashcards, and spaced reviews.',
                        style: TextStyle(
                          fontSize: 15,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        '1. Daily Study Goal',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: goalOptions.map((mins) {
                          final selected = _dailyGoalMinutes == mins;
                          final label = mins >= 60 ? '${mins ~/ 60}h' : '${mins}m';
                          return ChoiceChip(
                            label: Text(
                              label,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: selected
                                    ? Colors.white
                                    : colorScheme.onSurface,
                              ),
                            ),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setState(() => _dailyGoalMinutes = mins),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        '2. Choose a Starting Map',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._templates.map((t) {
                        final selected = _selectedTemplateId == t.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : Theme.of(context)
                                      .dividerColor
                                      .withValues(alpha: 0.3),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: ListTile(
                            onTap: () =>
                                setState(() => _selectedTemplateId = t.id),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: t.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(t.icon, color: t.color),
                            ),
                            title: Text(
                              t.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(t.subtitle),
                            trailing: selected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primary,
                                  )
                                : null,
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
                child: ElevatedButton(
                  onPressed: _isFinishing ? null : _finish,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isFinishing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Get Started',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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

