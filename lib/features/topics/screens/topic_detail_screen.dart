import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../focus/screens/start_focus_dialog.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../app/theme/app_colors.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/enums/study_activity_type.dart';
import '../providers/topic_stats_provider.dart';

class TopicDetailScreen extends ConsumerStatefulWidget {
  final String topicId;
  const TopicDetailScreen({super.key, required this.topicId});

  @override
  ConsumerState<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends ConsumerState<TopicDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topicAsync = ref.watch(topicFutureProvider(widget.topicId));

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: topicAsync.when(
          data: (t) => Text(t?.name ?? 'Topic Details', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18)),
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
                    title: const Text('Delete Topic?'),
                    content: const Text('This will permanently delete this topic and all its flashcards. Continue?'),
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
                  await ref.read(topicRepositoryProvider).deleteTopic(widget.topicId);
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
      body: topicAsync.when(
        data: (topic) {
          if (topic == null) return const Center(child: Text('Topic not found.'));
          
          final sectionAsync = ref.watch(sectionFutureProvider(topic.sectionId));
          return sectionAsync.when(
            data: (section) {
              if (section == null) return const SizedBox.shrink();
              final subjectAsync = ref.watch(subjectFutureProvider(section.subjectId));
              return subjectAsync.when(
                data: (subject) {
                  if (subject == null) return const SizedBox.shrink();

                  return Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        TabBar(
                          controller: _tabController,
                          labelColor: AppColors.primary,
                          unselectedLabelColor: Colors.grey.shade400,
                          indicatorColor: AppColors.primary,
                          indicatorWeight: 3,
                          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          tabs: const [
                            Tab(text: 'Overview'),
                            Tab(text: 'Notes'),
                            Tab(text: 'Flashcards'),
                            Tab(text: 'Stats'),
                          ],
                        ),
                        const Divider(height: 1, color: Colors.black12),
                        // Tab Bar View
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildOverviewTab(context, topic.id),
                            _buildNotesTab(context, topic),
                            const Center(child: Text('Flashcards go here')),
                            const Center(child: Text('Detailed Stats go here')),
                          ],
                        ),
                      ),
                    ],
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, stack) => const Center(child: Text('Error loading subject')),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, stack) => const Center(child: Text('Error loading section')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, stack) => const Center(child: Text('Error loading topic')),
      ),
    );
  }

  Widget _buildNotesTab(BuildContext context, domain.Topic topic) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('My Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: () => context.push('/topic-notes/${topic.id}'),
                icon: const Icon(Icons.edit, size: 18, color: AppColors.primary),
                label: const Text('Edit', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (topic.notes == null || topic.notes!.trim().isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200, style: BorderStyle.solid),
              ),
              child: Column(
                children: [
                  Icon(Icons.edit_document, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text('No notes yet.', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => context.push('/topic-notes/${topic.id}'),
                    style: ElevatedButton.styleFrom(
                      
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    child: const Text('Start Writing'),
                  ),
                ],
              ),
            )
          else
            Text(
              topic.notes!,
              style: const TextStyle(fontSize: 16, height: 1.6),
            ),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    if (seconds == 0) return '0m';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not scheduled';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    
    if (diff == -1) return 'Yesterday';
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff > 1) return 'In $diff days';
    if (diff < -1) return '${diff.abs()} days ago';
    return 'Unknown';
  }

  Widget _buildOverviewTab(BuildContext context, String topicId) {
    final statsAsync = ref.watch(topicStatsProvider(topicId));

    return statsAsync.when(
      data: (stats) {
        // Progress Logic (Simple mapping for now)
        String progressText = '0%';
        if (stats.status == TopicStatus.completed) progressText = '100%';
        if (stats.status == TopicStatus.inProgress) progressText = '50%';

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Progress and Time Row
              Row(
                children: [
                  Expanded(
                    child: _buildInfoBox('Progress', progressText, Icons.pie_chart_rounded, Colors.blue.shade400),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInfoBox('Study Time', _formatDuration(stats.totalStudyTimeSeconds), Icons.timer_rounded, Colors.orange.shade400),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Reviews and Flashcards Row
              Row(
                children: [
                  Expanded(
                    child: _buildInfoBox('Next Review', _formatDate(stats.reviewSchedule?.nextReviewDate), Icons.calendar_month_rounded, Colors.purple.shade400),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInfoBox('Flashcards', '${stats.flashcardCount} Cards', Icons.style_rounded, Colors.green.shade400),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
              
              const Text('Activities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              
              ...StudyActivityType.values.where((type) => stats.activityDurations[type]! > 0 || type == StudyActivityType.reading).map((type) {
                final duration = stats.activityDurations[type]!;
                final fraction = stats.totalStudyTimeSeconds > 0 ? duration / stats.totalStudyTimeSeconds : 0.0;
                
                Color color = Colors.grey;
                if (type == StudyActivityType.reading) {
                  color = Colors.blue;
                } else if (type == StudyActivityType.writing) {
                  color = Colors.orange;
                } else if (type == StudyActivityType.problemSolving) {
                  color = AppColors.primary;
                } else if (type == StudyActivityType.flashcards) {
                  color = Colors.green;
                } else if (type == StudyActivityType.revision) {
                  color = Colors.purple;
                }
                
                // Always show reading even if 0 as a placeholder, but others only if > 0
                return _buildActivityBar(
                  type.name.replaceAll(RegExp(r'(?<!^)(?=[A-Z])'), ' ').replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m.group(0)!.toUpperCase()), 
                  _formatDuration(duration), 
                  fraction, 
                  color,
                );
              }),
              
              const SizedBox(height: 32),
              
              // Actions
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    StartFocusDialog.show(context, topicId: topicId);
                  },
                  icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                  label: const Text('Start Focus', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/more/flashcards/review'),
                      icon: const Icon(Icons.style, color: AppColors.primary, size: 20),
                      label: const Text('Review', style: TextStyle(color: AppColors.primary)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/more/flashcards/create'),
                      icon: const Icon(Icons.add, color: AppColors.primary, size: 20),
                      label: const Text('Add Card', style: TextStyle(color: AppColors.primary)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error loading stats: $e')),
    );
  }

  Widget _buildInfoBox(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildActivityBar(String label, String time, double fraction, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(time, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}
