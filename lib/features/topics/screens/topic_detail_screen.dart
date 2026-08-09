import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../focus/screens/start_focus_dialog.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../app/theme/app_colors.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Topic Details', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 16)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black87),
            onPressed: () {},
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

                  return Column(
                    children: [
                      // Header Section
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${subject.name} → ${section.name} → ${topic.name}',
                              style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              topic.name,
                              style: const TextStyle(color: Colors.black87, fontSize: 28, fontWeight: FontWeight.bold),
                            ),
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
                          ],
                        ),
                      ),
                      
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
              const Text('My Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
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
                      backgroundColor: Colors.white,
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
              style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
            ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, String topicId) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress and Time Row
          Row(
            children: [
              Expanded(
                child: _buildInfoBox('Progress', '60%', Icons.pie_chart_rounded, Colors.blue.shade400),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoBox('Study Time', '2h 45m', Icons.timer_rounded, Colors.orange.shade400),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Reviews and Flashcards Row
          Row(
            children: [
              Expanded(
                child: _buildInfoBox('Next Review', 'Tomorrow', Icons.calendar_month_rounded, Colors.purple.shade400),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoBox('Flashcards', '18 Cards', Icons.style_rounded, Colors.green.shade400),
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          const Text('Activities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 16),
          
          _buildActivityBar('Reading', '45m', 0.25, Colors.blue),
          _buildActivityBar('Writing', '30m', 0.15, Colors.orange),
          _buildActivityBar('Problem Solving', '1h 10m', 0.45, AppColors.primary),
          _buildActivityBar('Flashcards', '20m', 0.15, Colors.green),
          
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
          Text(value, style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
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
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}
