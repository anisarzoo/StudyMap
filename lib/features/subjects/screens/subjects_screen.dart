import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/subject_provider.dart';
import '../providers/subject_stats_provider.dart';
import '../widgets/create_subject_dialog.dart';
import '../../../data/models/subject.dart';


class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'Subjects',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 24),
        ),
        leading: IconButton(
          icon: const Icon(Icons.search),
          onPressed: () {
            context.push('/search');
          },
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add, color: Colors.indigo.shade400, size: 20),
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const CreateSubjectDialog(),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: subjectsAsync.when(
        data: (subjects) {
          if (subjects.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.library_books_rounded, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    'No subjects yet',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16),
            itemCount: subjects.length,
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return _SubjectCard(subject: subject);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }
}

class _SubjectCard extends ConsumerWidget {
  final Subject subject;

  const _SubjectCard({required this.subject});

  IconData _getIcon() {
    switch (subject.iconName) {
      case 'science': return Icons.science_rounded;
      case 'calculate': return Icons.calculate_rounded;
      case 'history_edu': return Icons.history_edu_rounded;
      case 'language': return Icons.language_rounded;
      case 'computer': return Icons.computer_rounded;
      default: return Icons.book_rounded;
    }
  }

  Color _getColor() {
    final colors = [
      Colors.indigo.shade400,
      Colors.teal.shade400,
      Colors.green.shade400,
      Colors.orange.shade400,
      Colors.red.shade400,
    ];
    return colors[subject.colorIndex % colors.length];
  }

  String _formatDuration(int seconds) {
    if (seconds == 0) return '0m study time';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${minutes}m study time';
    return '${minutes}m study time';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseColor = _getColor();
    final statsAsync = ref.watch(subjectStatsProvider(subject.id));
    
    final progress = statsAsync.when(
      data: (stats) => stats.progress,
      loading: () => 0.0,
      error: (_, _) => 0.0,
    );
    
    final hours = statsAsync.when(
      data: (stats) => _formatDuration(stats.totalStudyTimeSeconds),
      loading: () => '...',
      error: (_, _) => 'Error',
    );

    return GestureDetector(
      onTap: () => context.go('/subjects/${subject.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Icon(_getIcon(), color: baseColor, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16, ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: TextStyle(
                          color: baseColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'progress',
                        style: TextStyle( fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: progress,
                      
                      valueColor: AlwaysStoppedAnimation<Color>(baseColor),
                      minHeight: 4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hours,
                    style: TextStyle( fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
