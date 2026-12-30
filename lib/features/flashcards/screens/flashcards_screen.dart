import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/flashcard_status.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/flashcard_repository.dart';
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
            backgroundColor: AppColors.success,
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Flashcards',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Import CSV / TSV',
            icon: const Icon(Icons.upload_file_rounded),
            onPressed: _importCsv,
          ),
          IconButton(
            tooltip: 'Create flashcard',
            icon: const Icon(
              Icons.add_circle,
              color: AppColors.primary,
              size: 28,
            ),
            onPressed: () => context.push('/flashcards/create'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'Due Today',
                    value: dueCardsAsync.value?.length.toString() ?? '-',
                    icon: Icons.calendar_today_rounded,
                    color: Colors.purple.shade400,
                    onTap: (dueCardsAsync.value?.isNotEmpty == true)
                        ? () => context.push('/flashcards/review')
                        : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'New',
                    value: newCardsAsync.value?.length.toString() ?? '-',
                    icon: Icons.star_rounded,
                    color: AppColors.info,
                    onTap: (newCardsAsync.value?.isNotEmpty == true)
                        ? () => context.push('/flashcards/review?status=newCard')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'Learning',
                    value: learningCardsAsync.value?.length.toString() ?? '-',
                    icon: Icons.sync_rounded,
                    color: AppColors.warning,
                    onTap: (learningCardsAsync.value?.isNotEmpty == true)
                        ? () =>
                            context.push('/flashcards/review?status=learning')
                        : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'Mastered',
                    value: masteredCardsAsync.value?.length.toString() ?? '-',
                    icon: Icons.verified_rounded,
                    color: AppColors.success,
                    onTap: (masteredCardsAsync.value?.isNotEmpty == true)
                        ? () =>
                            context.push('/flashcards/review?status=mastered')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Browse Cards',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (_selectedSubjectId != null ||
                    _selectedSectionId != null ||
                    _selectedTopicId != null ||
                    _selectedStatus != null)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedSubjectId = null;
                        _selectedSectionId = null;
                        _selectedTopicId = null;
                        _selectedStatus = null;
                      });
                    },
                    child: const Text('Clear Filters'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedStatus == null,
                    onSelected: (_) => setState(() => _selectedStatus = null),
                  ),
                  const SizedBox(width: 8),
                  for (final status in FlashcardStatus.values) ...[
                    FilterChip(
                      label: Text(_statusLabel(status)),
                      selected: _selectedStatus == status,
                      onSelected: (sel) => setState(
                        () => _selectedStatus = sel ? status : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            subjectsAsync.when(
              data: (subjects) {
                if (subjects.isEmpty) return const SizedBox.shrink();
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: subjects.map((s) {
                    final selected = _selectedSubjectId == s.id;
                    return ChoiceChip(
                      label: Text(s.name),
                      selected: selected,
                      onSelected: (sel) {
                        setState(() {
                          _selectedSubjectId = sel ? s.id : null;
                          _selectedSectionId = null;
                          _selectedTopicId = null;
                        });
                      },
                    );
                  }).toList(),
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
            const SizedBox(height: 12),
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
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          items.isEmpty
                              ? 'No flashcards yet. Create one or import a CSV/TSV file.'
                              : 'No flashcards match the selected filters.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        if (items.isEmpty) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _importCsv,
                            icon: const Icon(Icons.upload_file_rounded),
                            label: const Text('Import CSV / TSV'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return Column(
                  children: filtered.take(30).map((item) {
                    final badgeColor = _statusColor(item.card.status);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.25),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        title: Text(
                          item.card.front,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${item.subjectName} → ${item.topicName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _statusLabel(item.card.status),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                            ),
                          ),
                        ),
                        onTap: () => context.push(
                          '/flashcards/review?topicId=${item.topicId}',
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
            const Text(
              'Subjects',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            subjectsAsync.when(
              data: (subjects) {
                if (subjects.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Column(
                        children: [
                          Text(
                            'No subjects yet. Create one to add flashcards.',
                            style:
                                TextStyle(color: colorScheme.onSurfaceVariant),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => context.go('/subjects'),
                            child: const Text('Go to Subjects'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: subjects.length,
                  itemBuilder: (context, index) {
                    final subject = subjects[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.25),
                        ),
                      ),
                      child: Material(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.hardEdge,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          title: Text(
                            subject.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/subjects/${subject.id}'),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text('Could not load subjects. Please try again.'),
              ),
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

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 28),
                  if (onTap != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'START',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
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
            const Text(
              'Choose the topic to import cards into (CSV/TSV: front,back[,hint]):',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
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
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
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
        ElevatedButton(
          onPressed: _topicId == null
              ? null
              : () => Navigator.pop(context, _topicId),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Choose File'),
        ),
      ],
    );
  }
}
