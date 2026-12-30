import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_material_type.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/study_material.dart';
import '../../../data/models/topic.dart' as domain;
import '../../../data/repositories/study_material_repository.dart';
import 'topic_dialogs.dart';

class TopicMaterialsTab extends ConsumerWidget {
  final domain.Topic topic;
  const TopicMaterialsTab({super.key, required this.topic});

  Future<void> _openMaterial(
    BuildContext context,
    WidgetRef ref,
    StudyMaterial material,
  ) async {
    try {
      await ref.read(studyMaterialRepositoryProvider).openMaterial(material);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not open this material.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _shareMaterial(
    BuildContext context,
    StudyMaterial material,
  ) async {
    try {
      if (material.type == StudyMaterialType.webLink) {
        await SharePlus.instance.share(
          ShareParams(text: material.uri, subject: material.title),
        );
      } else {
        final appDocDir = await getApplicationDocumentsDirectory();
        final fullPath = p.join(appDocDir.path, material.uri);
        if (await File(fullPath).exists()) {
          await SharePlus.instance.share(
            ShareParams(files: [XFile(fullPath)], text: material.title),
          );
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File not found on device.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not share this material.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _bookmarkPage(
    BuildContext context,
    WidgetRef ref,
    StudyMaterial material,
  ) async {
    final controller = TextEditingController(
      text: material.lastPage?.toString() ?? '',
    );
    final result = await showDialog<int?>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Bookmark Page'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Last read page',
            hintText: 'e.g., 42 (leave empty to clear)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, -1),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final raw = controller.text.trim();
              if (raw.isEmpty) {
                Navigator.pop(dialogCtx, null);
                return;
              }
              final parsed = int.tryParse(raw);
              if (parsed == null || parsed < 1) {
                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a valid positive page number.'),
                  ),
                );
                return;
              }
              Navigator.pop(dialogCtx, parsed);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == -1) return;

    try {
      await ref
          .read(studyMaterialRepositoryProvider)
          .updateLastPage(material.id, result);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not update bookmark. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    StudyMaterial material,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Material?'),
        content: Text('Are you sure you want to remove "${material.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ref
            .read(studyMaterialRepositoryProvider)
            .deleteMaterial(material);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Material deleted.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                userFriendlyError(
                  e,
                  fallback: 'Could not delete material. Please try again.',
                ),
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materialsAsync = ref.watch(topicMaterialsStreamProvider(topic.id));
    final colorScheme = Theme.of(context).colorScheme;

    return materialsAsync.when(
      data: (materials) {
        if (materials.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 100),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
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
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () =>
                        showAddMaterialSheet(context, ref, topic.id),
                    icon: const Icon(Icons.add_rounded, color: Colors.white),
                    label: const Text('Add Material'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Materials (${materials.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showAddMaterialSheet(context, ref, topic.id),
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  label: const Text(
                    'Add',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...materials.map((material) {
              final isWeb = material.type == StudyMaterialType.webLink;
              final isPdf = material.fileExtension?.toLowerCase() == 'pdf';

              final IconData iconData;
              final Color iconColor;
              if (isWeb) {
                iconData = Icons.link_rounded;
                iconColor = AppColors.info;
              } else if (isPdf) {
                iconData = Icons.picture_as_pdf_rounded;
                iconColor = AppColors.error;
              } else {
                iconData = Icons.description_rounded;
                iconColor = Colors.teal;
              }

              final subtitleText = isWeb
                  ? material.uri
                  : '${(material.fileExtension ?? 'FILE').toUpperCase()} • ${formatFileSizeBytes(material.fileSizeBytes)}';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.25),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconData, color: iconColor, size: 26),
                  ),
                  title: Text(
                    material.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        if (material.lastPage != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Page ${material.lastPage}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onSelected: (value) {
                      if (value == 'open') {
                        _openMaterial(context, ref, material);
                      } else if (value == 'bookmark') {
                        _bookmarkPage(context, ref, material);
                      } else if (value == 'rename') {
                        showRenameMaterialDialog(context, ref, material);
                      } else if (value == 'share') {
                        _shareMaterial(context, material);
                      } else if (value == 'delete') {
                        _confirmDelete(context, ref, material);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'open',
                        child: Row(
                          children: [
                            Icon(Icons.open_in_new_rounded, size: 20),
                            SizedBox(width: 12),
                            Text('Open'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'bookmark',
                        child: Row(
                          children: [
                            Icon(Icons.bookmark_outline_rounded, size: 20),
                            SizedBox(width: 12),
                            Text('Bookmark Page'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 20),
                            SizedBox(width: 12),
                            Text('Rename'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'share',
                        child: Row(
                          children: [
                            Icon(Icons.share_rounded, size: 20),
                            SizedBox(width: 12),
                            Text('Share'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: AppColors.error,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Delete',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _openMaterial(context, ref, material),
                ),
              );
            }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(
        child: Text('Could not load materials. Please try again.'),
      ),
    );
  }
}

