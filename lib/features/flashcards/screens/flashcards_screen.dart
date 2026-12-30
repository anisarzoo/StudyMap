import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/flashcard_status.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../../shared/widgets/custom_dropdown.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/flashcards_provider.dart';
import '../providers/topic_selection_providers.dart';

class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  String? _selectedSubjectId;
  String? _selectedSectionId;
  String? _selectedTopicId;
  FlashcardStatus? _selectedStatus;

  Future<void> _importCsv() async {
    try {
      final topicId = await showDialog<String>(
        context: context,
        builder: (_) => const _PickTopicForImportDialog(),
      );
      if (topicId == null || !mounted) return;

      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'tsv', 'txt'],
      );
      if (result.isEmpty || result.first.path == null || !mounted) return;

      final raw = await File(result.first.path!).readAsString();
      final count = await ref
          .read(flashcardRepositoryProvider)
          .importFlashcardsFromCsv(topicId: topicId, csvContent: raw);

      if (!mounted) return;
      if (count == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No valid rows found. Use columns: front,back[,hint].',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported $count ${count == 1 ? 'flashcard' : 'flashcards'}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not import flashcards. Please check the file.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dueCardsAsync = ref.watch(dueFlashcardsProvider);
    final newCardsAsync = ref.watch(newFlashcardsProvider);
    final learningCardsAsync = ref.watch(learningFlashcardsProvider);
    final masteredCardsAsync = ref.watch(masteredFlashcardsProvider);
    final allCardsAsync = ref.watch(allActiveFlashcardsWithContextProvider);
    final subjectsAsync = ref.watch(subjectsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcards'),
        actions: [
          IconButton(
            tooltip: 'Import CSV / TSV',
            icon: const Icon(Icons.upload_file_rounded),
            onPressed: _importCsv,
          ),
          IconButton(
            tooltip: 'Create flashcard',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push('/flashcards/create'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _QueueStatTile(
                    title: 'Due Today',
                    value: dueCardsAsync.value?.length.toString() ?? '–',
                    accent: scheme.primary,
                    onTap: (dueCardsAsync.value?.isNotEmpty == true)
                        ? () => context.push('/flashcards/review')
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QueueStatTile(
                    title: 'New',
                    value: newCardsAsync.value?.length.toString() ?? '–',
                    accent: AppColors.info,
                    onTap: (newCardsAsync.value?.isNotEmpty == true)
                        ? () => context.push('/flashcards/review?status=newCard')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QueueStatTile(
                    title: 'Learning',
                    value: learningCardsAsync.value?.length.toString() ?? '–',
                    accent: AppColors.warning,
                    onTap: (learningCardsAsync.value?.isNotEmpty == true)
                        ? () =>
                            context.push('/flashcards/review?status=learning')
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QueueStatTile(
                    title: 'Mastered',
                    value: masteredCardsAsync.value?.length.toString() ?? '–',
                    accent: AppColors.success,
                    onTap: (masteredCardsAsync.value?.isNotEmpty == true)
                        ? () =>
                            context.push('/flashcards/review?status=mastered')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            AppSectionLabel(
              'Browse Cards',
              actionLabel: (_selectedSubjectId != null ||
                      _selectedSectionId != null ||
                      _selectedTopicId != null ||
                      _selectedStatus != null)
                  ? 'Clear'
                  : null,
              onAction: () {
                setState(() {
                  _selectedSubjectId = null;
                  _selectedSectionId = null;
                  _selectedTopicId = null;
                  _selectedStatus = null;
                });
              },
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedStatus == null,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedStatus = null),
                  ),
                  const SizedBox(width: 8),
                  for (final status in FlashcardStatus.values) ...[
                    FilterChip(
                      label: Text(_statusLabel(status)),
                      selected: _selectedStatus == status,
                      showCheckmark: false,
                      onSelected: (sel) => setState(
                        () => _selectedStatus = sel ? status : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            subjectsAsync.when(
              data: (subjects) {
                if (subjects.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: subjects.map((s) {
                      final selected = _selectedSubjectId == s.id;
                      return ChoiceChip(
                        label: Text(s.name),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (sel) {
                          setState(() {
                            _selectedSubjectId = sel ? s.id : null;
                            _selectedSectionId = null;
                            _selectedTopicId = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            if (_selectedSubjectId != null)
              ref.watch(sectionsForSubjectProvider(_selectedSubjectId!)).when(
                    data: (sections) {
                      if (sections.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: sections.map((sec) {
                            return ChoiceChip(
                              label: Text(sec.name),
                              selected: _selectedSectionId == sec.id,
                              showCheckmark: false,
                              onSelected: (sel) {
                                setState(() {
                                  _selectedSectionId = sel ? sec.id : null;
                                  _selectedTopicId = null;
                                });
                              },
                            );
                          }).toList(),
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
            if (_selectedSectionId != null)
              ref.watch(topicsForSectionProvider(_selectedSectionId!)).when(
                    data: (topics) {
                      if (topics.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: topics.map((t) {
                            return ChoiceChip(
                              label: Text(t.name),
                              selected: _selectedTopicId == t.id,
                              showCheckmark: false,
                              onSelected: (sel) {
                                setState(() {
                                  _selectedTopicId = sel ? t.id : null;
                                });
                              },
                            );
                          }).toList(),
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
            const SizedBox(height: 14),
            allCardsAsync.when(
              data: (items) {
                final filtered = items.where((item) {
                  if (_selectedStatus != null &&
                      item.card.status != _selectedStatus) {
                    return false;
                  }
                  if (_selectedSubjectId != null &&
                      item.subjectId != _selectedSubjectId) {
                    return false;
                  }
                  if (_selectedSectionId != null &&
                      item.sectionId != _selectedSectionId) {
                    return false;
                  }
                  if (_selectedTopicId != null &&
                      item.topicId != _selectedTopicId) {
                    return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          items.isEmpty
                              ? 'No flashcards yet. Create one or import a CSV/TSV file.'
                              : 'No flashcards match the selected filters.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        if (items.isEmpty) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _importCsv,
                            icon: const Icon(Icons.upload_file_rounded, size: 18),
                            label: const Text('Import CSV / TSV'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return AppListGroup(
                  dividerIndent: 16,
                  children: filtered.take(30).map((item) {
                    final badgeColor = _statusColor(item.card.status);
                    return InkWell(
                      onTap: () => context.push(
                        '/flashcards/review?topicId=${item.topicId}',
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.card.front,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.subjectName} · ${item.topicName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            AppStatusPill(
                              label: _statusLabel(item.card.status),
                              color: badgeColor,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Text(
                'Could not load flashcards. Please try again.',
              ),
            ),
            const SizedBox(height: 28),
            const AppSectionLabel('By Subject'),
            subjectsAsync.when(
              data: (subjects) {
                if (subjects.isEmpty) {
                  return AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: TextButton(
                        onPressed: () => context.go('/subjects'),
                        child: const Text('Go to Subjects'),
                      ),
                    ),
                  );
                }
                return AppListGroup(
                  dividerIndent: 16,
                  children: subjects.map((subject) {
                    return AppListRow(
                      title: subject.name,
                      onTap: () => context.push('/subjects/${subject.id}'),
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Text('Could not load subjects.'),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(FlashcardStatus status) {
    switch (status) {
      case FlashcardStatus.newCard:
        return 'New';
      case FlashcardStatus.learning:
        return 'Learning';
      case FlashcardStatus.review:
        return 'Review';
      case FlashcardStatus.mastered:
        return 'Mastered';
    }
  }

  Color _statusColor(FlashcardStatus status) {
    switch (status) {
      case FlashcardStatus.newCard:
        return AppColors.info;
      case FlashcardStatus.learning:
        return AppColors.warning;
      case FlashcardStatus.review:
        return AppColors.primary;
      case FlashcardStatus.mastered:
        return AppColors.success;
    }
  }
}

class _QueueStatTile extends StatelessWidget {
  final String title;
  final String value;
  final Color accent;
  final VoidCallback? onTap;

  const _QueueStatTile({
    required this.title,
    required this.value,
    required this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickTopicForImportDialog extends ConsumerStatefulWidget {
  const _PickTopicForImportDialog();

  @override
  ConsumerState<_PickTopicForImportDialog> createState() =>
      _PickTopicForImportDialogState();
}

class _PickTopicForImportDialogState
    extends ConsumerState<_PickTopicForImportDialog> {
  String? _subjectId;
  String? _sectionId;
  String? _topicId;

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);

    return AlertDialog(
      title: const Text('Import Flashcards'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose the topic to import cards into (CSV/TSV: front,back[,hint]):',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            subjectsAsync.when(
              data: (subjects) => CustomDropdownFormField<String>(
                value: _subjectId,
                hint: 'Select Subject',
                emptyMessage: 'Create a subject first.',
                items: subjects
                    .map((s) =>
                        DropdownMenuItem(value: s.id, child: Text(s.name)))
                    .toList(),
                onChanged: (val) => setState(() {
                  _subjectId = val;
                  _sectionId = null;
                  _topicId = null;
                }),
              ),
              loading: () => const CircularProgressIndicator(),
              error: (_, _) => const Text('Could not load subjects.'),
            ),
            if (_subjectId != null) ...[
              const SizedBox(height: 10),
              ref.watch(sectionsForSubjectProvider(_subjectId!)).when(
                    data: (sections) => CustomDropdownFormField<String>(
                      value: _sectionId,
                      hint: 'Select Section',
                      emptyMessage: 'Create a section first.',
                      items: sections
                          .map((s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() {
                        _sectionId = val;
                        _topicId = null;
                      }),
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (_, _) => const Text('Could not load sections.'),
                  ),
            ],
            if (_sectionId != null) ...[
              const SizedBox(height: 10),
              ref.watch(topicsForSectionProvider(_sectionId!)).when(
                    data: (topics) => CustomDropdownFormField<String>(
                      value: _topicId,
                      hint: 'Select Topic',
                      emptyMessage: 'Create a topic first.',
                      items: topics
                          .map((t) => DropdownMenuItem(
                                value: t.id,
                                child: Text(t.name),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() => _topicId = val),
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (_, _) => const Text('Could not load topics.'),
                  ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _topicId == null
              ? null
              : () => Navigator.pop(context, _topicId),
          child: const Text('Choose File'),
        ),
      ],
    );
  }
}
