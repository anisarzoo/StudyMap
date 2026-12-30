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
import '../../../shared/widgets/app_ui.dart';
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
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: AppEmptyState(
              icon: Icons.folder_open_rounded,
              title: 'No materials yet',
              message:
                  'Attach PDFs, textbook chapters, problem sets, or reference links.',
              actionLabel: 'Add Material',
              actionIcon: Icons.add_rounded,
              onAction: () => showAddMaterialSheet(context, ref, topic.id),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppSectionLabel(
                  '${materials.length} ${materials.length == 1 ? 'item' : 'items'}',
                  padding: EdgeInsets.zero,
                ),
                TextButton.icon(
                  onPressed: () => showAddMaterialSheet(context, ref, topic.id),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...materials.map((material) {
              final isWeb = material.type == StudyMaterialType.webLink;
              final isPdf = material.fileExtension?.toLowerCase() == 'pdf';

              final IconData iconData;
              if (isWeb) {
                iconData = Icons.link_rounded;
              } else if (isPdf) {
                iconData = Icons.picture_as_pdf_outlined;
              } else {
                iconData = Icons.description_outlined;
              }

              final subtitleText = isWeb
                  ? material.uri
                  : '${(material.fileExtension ?? 'FILE').toUpperCase()} · ${formatFileSizeBytes(material.fileSizeBytes)}';

              return AppCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                onTap: () => _openMaterial(context, ref, material),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        iconData,
                        color: colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            material.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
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
                                AppStatusPill(
                                  label: 'p. ${material.lastPage}',
                                  color: colorScheme.primary,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert_rounded,
                        size: 19,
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
                              Icon(Icons.open_in_new_rounded, size: 19),
                              SizedBox(width: 12),
                              Text('Open'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'bookmark',
                          child: Row(
                            children: [
                              Icon(Icons.bookmark_outline_rounded, size: 19),
                              SizedBox(width: 12),
                              Text('Bookmark Page'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'rename',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 19),
                              SizedBox(width: 12),
                              Text('Rename'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'share',
                          child: Row(
                            children: [
                              Icon(Icons.share_outlined, size: 19),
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
                                size: 19,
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
                  ],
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

