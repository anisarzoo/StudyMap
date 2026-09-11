import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../focus/screens/start_focus_dialog.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../data/repositories/study_material_repository.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../data/models/study_material.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../flashcards/providers/flashcards_provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/enums/topic_status.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/enums/study_material_type.dart';
import '../../../core/enums/flashcard_status.dart';
import '../../../core/enums/review_stage.dart';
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
    _tabController = TabController(length: 5, vsync: this);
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
      floatingActionButton: topicAsync.value != null
          ? FloatingActionButton.extended(
              onPressed: () {
                StartFocusDialog.show(
                  context,
                  topicId: widget.topicId,
                  initialActivityType: StudyActivityType.reading,
                );
              },
              backgroundColor: AppColors.primary,
              elevation: 4,
              icon: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
              label: const Text('Start Focus', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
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
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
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
                            Tab(text: 'Materials'),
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
                            _buildMaterialsTab(context, topic),
                            _buildNotesTab(context, topic),
                            _buildFlashcardsTab(context, topic),
                            _buildStatsTab(context, topic),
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
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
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
                      onPressed: () => context.push('/flashcards/review?topicId=$topicId'),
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
                      onPressed: () => _showCreateFlashcardDialog(context, topicId),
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

  Widget _buildMaterialsTab(BuildContext context, domain.Topic topic) {
    final materialsAsync = ref.watch(topicMaterialsStreamProvider(topic.id));

    return materialsAsync.when(
      data: (materials) {
        if (materials.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.folder_open_rounded,
                      size: 38,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'No Study Materials Yet',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Attach PDFs, textbook chapters, problem sets, or web links directly to this topic.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showAddMaterialSheet(context, topic.id),
                    icon: const Icon(Icons.add_rounded, color: Colors.white),
                    label: const Text('Add Material', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Materials (${materials.length})',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => _showAddMaterialSheet(context, topic.id),
                  icon: const Icon(Icons.add_rounded, size: 20, color: AppColors.primary),
                  label: const Text('Add', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...materials.map((material) => _buildMaterialCard(context, material)),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading materials: $e')),
    );
  }

  Widget _buildMaterialCard(BuildContext context, StudyMaterial material) {
    final isWeb = material.type == StudyMaterialType.webLink;
    final isPdf = material.fileExtension?.toLowerCase() == 'pdf';

    Color iconBgColor;
    IconData iconData;
    Color iconColor;

    if (isWeb) {
      iconBgColor = Colors.blue.shade50;
      iconData = Icons.link_rounded;
      iconColor = Colors.blue.shade700;
    } else if (isPdf) {
      iconBgColor = Colors.red.shade50;
      iconData = Icons.picture_as_pdf_rounded;
      iconColor = Colors.red.shade700;
    } else {
      iconBgColor = Colors.teal.shade50;
      iconData = Icons.description_rounded;
      iconColor = Colors.teal.shade700;
    }

    String subtitleText;
    if (isWeb) {
      subtitleText = material.uri;
    } else {
      final ext = (material.fileExtension ?? 'FILE').toUpperCase();
      final size = _formatFileSize(material.fileSizeBytes);
      subtitleText = '$ext • $size';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(iconData, color: iconColor, size: 26),
        ),
        title: Text(
          material.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            subtitleText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
          onSelected: (value) async {
            if (value == 'open') {
              _openMaterialItem(context, material);
            } else if (value == 'share') {
              _shareMaterialItem(context, material);
            } else if (value == 'delete') {
              _confirmDeleteMaterial(context, material);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'open',
              child: Row(
                children: [
                  Icon(Icons.open_in_new_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Open'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'share',
              child: Row(
                children: [
                  Icon(Icons.share_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Share'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                  SizedBox(width: 12),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
        onTap: () => _openMaterialItem(context, material),
      ),
    );
  }

  void _showAddMaterialSheet(BuildContext context, String topicId) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text(
                  'Add Study Material',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.upload_file_rounded, color: Colors.red.shade700),
                ),
                title: const Text('Attach Local Document / PDF', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Choose a PDF, document, or image from your device'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndAddFile(context, topicId);
                },
              ),
              const Divider(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.link_rounded, color: Colors.blue.shade700),
                ),
                title: const Text('Add Web Link', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Link to lecture video, Google Drive, or webpage'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showAddWebLinkDialog(context, topicId);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndAddFile(BuildContext context, String topicId) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt', 'epub', 'png', 'jpg', 'jpeg'],
      );

      if (result.isEmpty || result.first.path == null) {
        return;
      }

      final sourcePath = result.first.path!;
      final originalName = p.basenameWithoutExtension(sourcePath);

      if (!context.mounted) return;

      final titleController = TextEditingController(text: originalName);
      final confirmedTitle = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save Material'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Name of this study material:'),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, titleController.text.trim()),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              child: const Text('Save'),
            ),
          ],
        ),
      );

      if (confirmedTitle != null && confirmedTitle.isNotEmpty) {
        await ref.read(studyMaterialRepositoryProvider).addLocalFile(
              topicId: topicId,
              sourceFilePath: sourcePath,
              customTitle: confirmedTitle,
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Study material attached successfully!')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to attach file: $e')),
        );
      }
    }
  }

  Future<void> _showAddWebLinkDialog(BuildContext context, String topicId) async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Web Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title (e.g. MIT Lecture 1)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: 'URL (e.g. https://...)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.trim().isEmpty || urlController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Save Link'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(studyMaterialRepositoryProvider).addWebLink(
            topicId: topicId,
            title: titleController.text.trim(),
            url: urlController.text.trim(),
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Web link added successfully!')),
        );
      }
    }
  }

  Future<void> _openMaterialItem(BuildContext context, StudyMaterial material) async {
    try {
      await ref.read(studyMaterialRepositoryProvider).openMaterial(material);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open material: $e')),
        );
      }
    }
  }

  Future<void> _shareMaterialItem(BuildContext context, StudyMaterial material) async {
    if (material.type == StudyMaterialType.webLink) {
      await SharePlus.instance.share(
        ShareParams(text: material.uri, subject: material.title),
      );
    } else {
      final appDocDir = await getApplicationDocumentsDirectory();
      final fullPath = p.join(appDocDir.path, material.uri);
      if (File(fullPath).existsSync()) {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(fullPath)], text: material.title),
        );
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File not found on device.')),
          );
        }
      }
    }
  }

  Future<void> _confirmDeleteMaterial(BuildContext context, StudyMaterial material) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Material?'),
        content: Text('Are you sure you want to remove "${material.title}"?'),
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
      await ref.read(studyMaterialRepositoryProvider).deleteMaterial(material);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Material deleted')),
        );
      }
    }
  }

  String _formatFileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Widget _buildFlashcardsTab(BuildContext context, domain.Topic topic) {
    final flashcardsAsync = ref.watch(topicFlashcardsProvider(topic.id));

    return flashcardsAsync.when(
      data: (cards) {
        if (cards.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.style_rounded, size: 38, color: Colors.purple.shade400),
                  ),
                  const SizedBox(height: 20),
                  const Text('No Flashcards Yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    'Create flashcards for formulas, definitions, and active recall practice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateFlashcardDialog(context, topic.id),
                    icon: const Icon(Icons.add_rounded, color: Colors.white),
                    label: const Text('Add Flashcard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 20.0, bottom: 90.0),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Flashcards (${cards.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    if (cards.isNotEmpty) ...[
                      TextButton.icon(
                        onPressed: () => context.push('/flashcards/review?topicId=${topic.id}'),
                        icon: const Icon(Icons.play_circle_fill_rounded, size: 18, color: AppColors.primary),
                        label: const Text('Practice', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 4),
                    ],
                    TextButton.icon(
                      onPressed: () => _showCreateFlashcardDialog(context, topic.id),
                      icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                      label: const Text('Add Card', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...cards.map((card) => _buildTopicFlashcardItem(context, card)),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading flashcards: $e')),
    );
  }

  Widget _buildTopicFlashcardItem(BuildContext context, Flashcard card) {
    Color badgeColor;
    String badgeText;

    switch (card.status) {
      case FlashcardStatus.mastered:
        badgeColor = Colors.green.shade600;
        badgeText = 'Mastered';
        break;
      case FlashcardStatus.learning:
        badgeColor = Colors.orange.shade700;
        badgeText = 'Learning';
        break;
      case FlashcardStatus.newCard:
      default:
        badgeColor = Colors.blue.shade600;
        badgeText = 'New';
        break;
    }

    return _FlashcardItemWidget(
      card: card,
      badgeColor: badgeColor,
      badgeText: badgeText,
      onDelete: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Flashcard?'),
            content: const Text('Are you sure you want to delete this card?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        );

        if (confirm == true) {
          await ref.read(flashcardRepositoryProvider).deleteFlashcard(card.id);
        }
      },
    );
  }

  Future<void> _showCreateFlashcardDialog(BuildContext context, String topicId) async {
    final frontController = TextEditingController();
    final backController = TextEditingController();
    final hintController = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Flashcard'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: frontController,
                decoration: const InputDecoration(
                  labelText: 'Front (Question / Concept)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: backController,
                decoration: const InputDecoration(
                  labelText: 'Back (Answer / Explanation)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: hintController,
                decoration: const InputDecoration(
                  labelText: 'Hint (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (frontController.text.trim().isEmpty || backController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Save Card'),
          ),
        ],
      ),
    );

    if (created == true) {
      await ref.read(flashcardRepositoryProvider).createFlashcard(
            topicId: topicId,
            front: frontController.text.trim(),
            back: backController.text.trim(),
            hint: hintController.text.trim().isEmpty ? null : hintController.text.trim(),
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashcard created!')),
        );
      }
    }
  }

  Widget _buildStatsTab(BuildContext context, domain.Topic topic) {
    final statsAsync = ref.watch(topicStatsProvider(topic.id));

    return statsAsync.when(
      data: (stats) {
        return SingleChildScrollView(
          padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 20.0, bottom: 90.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Topic Status Selector
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Topic Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    Row(
                      children: TopicStatus.values.map((status) {
                        final isSelected = topic.status == status;
                        String label = 'Not Started';
                        Color activeColor = Colors.grey;
                        if (status == TopicStatus.inProgress) {
                          label = 'In Progress';
                          activeColor = Colors.orange;
                        } else if (status == TopicStatus.completed) {
                          label = 'Completed';
                          activeColor = Colors.green;
                        }

                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0),
                            child: ChoiceChip(
                              label: Center(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? Colors.white : Colors.grey.shade700,
                                  ),
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: activeColor,
                              showCheckmark: false,
                              onSelected: (selected) async {
                                if (selected && topic.status != status) {
                                  final updated = topic.copyWith(status: status);
                                  await ref.read(topicRepositoryProvider).updateTopic(updated);
                                  ref.invalidate(topicFutureProvider(topic.id));
                                }
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Overview Metrics Grid
              Row(
                children: [
                  Expanded(
                    child: _buildInfoBox(
                      'Total Study Time',
                      _formatDuration(stats.totalStudyTimeSeconds),
                      Icons.timer_rounded,
                      Colors.orange.shade400,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInfoBox(
                      'Flashcards',
                      '${stats.flashcardCount} cards',
                      Icons.style_rounded,
                      Colors.green.shade400,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Spaced Repetition Review Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.calendar_month_rounded, color: Colors.purple.shade700, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Review Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(
                            stats.reviewSchedule != null
                                ? 'Stage: ${stats.reviewSchedule!.currentStage.displayName} • Due ${_formatDate(stats.reviewSchedule!.nextReviewDate)}'
                                : 'No review scheduled yet. Complete a session to schedule.',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Activity Distribution
              const Text('Time by Study Activity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...StudyActivityType.values.map((type) {
                final duration = stats.activityDurations[type] ?? 0;
                final fraction = stats.totalStudyTimeSeconds > 0 ? duration / stats.totalStudyTimeSeconds : 0.0;

                Color color;
                switch (type) {
                  case StudyActivityType.reading:
                    color = Colors.blue.shade400;
                    break;
                  case StudyActivityType.writing:
                    color = Colors.purple.shade400;
                    break;
                  case StudyActivityType.problemSolving:
                    color = Colors.orange.shade400;
                    break;
                  case StudyActivityType.flashcards:
                    color = Colors.green.shade400;
                    break;
                  case StudyActivityType.revision:
                    color = Colors.indigo.shade400;
                    break;
                  case StudyActivityType.other:
                    color = Colors.grey.shade400;
                    break;
                }

                String typeName;
                switch (type) {
                  case StudyActivityType.problemSolving:
                    typeName = 'Problem Solving';
                    break;
                  default:
                    typeName = type.name[0].toUpperCase() + type.name.substring(1);
                    break;
                }

                return _buildActivityBar(typeName, _formatDuration(duration), fraction, color);
              }),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading stats: $e')),
    );
  }
}

class _FlashcardItemWidget extends StatefulWidget {
  final Flashcard card;
  final Color badgeColor;
  final String badgeText;
  final VoidCallback onDelete;

  const _FlashcardItemWidget({
    required this.card,
    required this.badgeColor,
    required this.badgeText,
    required this.onDelete,
  });

  @override
  State<_FlashcardItemWidget> createState() => _FlashcardItemWidgetState();
}

class _FlashcardItemWidgetState extends State<_FlashcardItemWidget> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.badgeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.badgeText,
                      style: TextStyle(
                        color: widget.badgeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        _isExpanded ? 'Hide Answer' : 'Tap to reveal',
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: Colors.grey.shade500,
                        size: 18,
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: widget.onDelete,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.card.front,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              if (_isExpanded) ...[
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.card.back,
                        style: TextStyle(color: Colors.grey.shade800, fontSize: 14, height: 1.5),
                      ),
                    ),
                  ],
                ),
                if (widget.card.hint != null && widget.card.hint!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, color: Colors.amber.shade700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Hint: ${widget.card.hint!}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}


