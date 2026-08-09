import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/section_provider.dart';
import '../providers/section_stats_provider.dart';
import '../providers/subject_stats_provider.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/models/section.dart';
import '../widgets/create_section_dialog.dart';
import '../../../app/theme/app_colors.dart';

class SubjectDetailScreen extends ConsumerWidget {
  final String subjectId;
  const SubjectDetailScreen({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider(subjectId));
    final subjectAsync = ref.watch(subjectFutureProvider(subjectId));
    final subjectStatsAsync = ref.watch(subjectStatsProvider(subjectId));

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: subjectAsync.when(
          data: (s) => Text(s?.name ?? 'Subject', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18)),
          loading: () => const Text('Loading...', style: TextStyle(color: Colors.white)),
          error: (_, stack) => const Text('Error', style: TextStyle(color: Colors.white)),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) async {
              if (value == 'delete') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Subject?'),
                    content: const Text('This will archive the subject and hide it from your list. Continue?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true), 
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref.read(subjectRepositoryProvider).archiveSubject(subjectId);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => CreateSectionDialog(subjectId: subjectId),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Section', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              subjectStatsAsync.when(
                data: (stats) => _buildProgressCard(context, stats),
                loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
                error: (e, _) => Padding(padding: const EdgeInsets.all(24), child: Center(child: Text('Error loading stats: $e'))),
              ),
              const SizedBox(height: 32),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.0),
                child: Text('Sections', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              sectionsAsync.when(
                data: (sections) {
                  if (sections.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No sections yet. Tap + Add Section to get started.', style: TextStyle())),
                    );
                  }
                  return ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(left: 20, right: 20, bottom: 100),
                    itemCount: sections.length,
                    onReorderItem: (oldIndex, newIndex) {
                      final list = List<Section>.from(sections);
                      final item = list.removeAt(oldIndex);
                      list.insert(newIndex, item);
                      ref.read(sectionRepositoryProvider).updateSectionOrders(list);
                    },
                    itemBuilder: (context, index) {
                      final section = sections[index];
                      // Wrap _buildSectionCard in a widget with a key
                      return Container(
                        key: ValueKey(section.id),
                        child: _buildSectionCard(context, section, index),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => const Center(child: Text('Error loading sections', style: TextStyle(color: Colors.red))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(int seconds) {
    if (seconds == 0) return '0m';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  Widget _buildProgressCard(BuildContext context, SubjectStats stats) {
    final progressPct = (stats.progress * 100).toInt();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Progress', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text('$progressPct%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: stats.progress,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade400),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatMetric('Study Time', _formatDuration(stats.totalStudyTimeSeconds)),
              Container(width: 1, height: 32, color: Colors.grey.shade300),
              _buildStatMetric('Reviews Due', '${stats.reviewsDue}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatMetric(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle( fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildSectionCard(BuildContext context, Section section, int index) {
    final numberStr = (index + 1).toString().padLeft(2, '0');
    return Consumer(
      builder: (context, ref, child) {
        final statsAsync = ref.watch(sectionStatsProvider(section.id));
        
        final progressText = statsAsync.when(
          data: (stats) => '${(stats.progress * 100).toInt()}%',
          loading: () => '...',
          error: (_, _) => '!',
        );

        return Material(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.hardEdge,
          child: InkWell(
            onTap: () => context.push('/subjects/$subjectId/sections/${section.id}'),
            child: Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      numberStr,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,  
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      section.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    progressText,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right,  size: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
