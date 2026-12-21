import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/models/study_material.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/repositories/study_material_repository.dart';

Future<void> showAddMaterialSheet(
  BuildContext context,
  WidgetRef ref,
  String topicId,
) {
  return showModalBottomSheet<void>(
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
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.upload_file_rounded,
                  color: AppColors.error,
                ),
              ),
              title: const Text(
                'Attach Local Document / PDF',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Choose a PDF, document, or image from your device',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickAndAddFile(context, ref, topicId);
              },
            ),
            const Divider(height: 16),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.link_rounded, color: AppColors.info),
              ),
              title: const Text(
                'Add Web Link',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Link to lecture video, Google Drive, or webpage',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                showAddWebLinkDialog(context, ref, topicId);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _pickAndAddFile(
  BuildContext context,
  WidgetRef ref,
  String topicId,
) async {
  try {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'pdf',
        'doc',
        'docx',
        'ppt',
        'pptx',
        'txt',
        'epub',
        'png',
        'jpg',
        'jpeg',
      ],
    );

    if (result.isEmpty || result.first.path == null || !context.mounted) {
      return;
    }

    final sourcePath = result.first.path!;
    final originalName = p.basenameWithoutExtension(sourcePath);

    final confirmedTitle = await showDialog<String>(
      context: context,
      builder: (_) => _SingleTextPromptDialog(
        title: 'Save Material',
        description: 'Name of this study material:',
        labelText: 'Title',
        initialValue: originalName,
        confirmText: 'Save',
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
          const SnackBar(content: Text('Study material attached.')),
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
              fallback: 'Failed to attach file. Please try again.',
            ),
          ),
        ),
      );
    }
  }
}

Future<void> showRenameMaterialDialog(
  BuildContext context,
  WidgetRef ref,
  StudyMaterial material,
) async {
  final newTitle = await showDialog<String>(
    context: context,
    builder: (_) => _SingleTextPromptDialog(
      title: 'Rename Material',
      description: 'Update the title for this material:',
      labelText: 'Title',
      initialValue: material.title,
      confirmText: 'Save',
    ),
  );
  if (newTitle == null || newTitle.isEmpty || newTitle == material.title) {
    return;
  }
  try {
    await ref
        .read(studyMaterialRepositoryProvider)
        .renameMaterial(material.id, newTitle);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyError(
              e,
              fallback: 'Could not rename material. Please try again.',
            ),
          ),
        ),
      );
    }
  }
}

Future<void> showAddWebLinkDialog(
  BuildContext context,
  WidgetRef ref,
  String topicId,
) async {
  final result = await showDialog<({String title, String url})>(
    context: context,
    builder: (_) => const _AddWebLinkDialog(),
  );
  if (result == null) return;

  try {
    await ref.read(studyMaterialRepositoryProvider).addWebLink(
          topicId: topicId,
          title: result.title,
          url: result.url,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Web link added.')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyError(
              e,
              fallback: 'Could not add web link. Check the URL and try again.',
            ),
          ),
        ),
      );
    }
  }
}

Future<void> showFlashcardEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required String topicId,
  Flashcard? existing,
}) async {
  final result = await showDialog<({String front, String back, String? hint})>(
    context: context,
    builder: (_) => _FlashcardEditorDialog(existing: existing),
  );
  if (result == null) return;

  try {
    final repo = ref.read(flashcardRepositoryProvider);
    if (existing == null) {
      await repo.createFlashcard(
        topicId: topicId,
        front: result.front,
        back: result.back,
        hint: result.hint,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashcard created!')),
        );
      }
    } else {
      await repo.updateFlashcard(
        id: existing.id,
        front: result.front,
        back: result.back,
        hint: result.hint,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashcard updated!')),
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
              fallback: 'Could not save flashcard. Please try again.',
            ),
          ),
        ),
      );
    }
  }
}

class _SingleTextPromptDialog extends StatefulWidget {
  final String title;
  final String description;
  final String labelText;
  final String initialValue;
  final String confirmText;

  const _SingleTextPromptDialog({
    required this.title,
    required this.description,
    required this.labelText,
    required this.initialValue,
    required this.confirmText,
  });

  @override
  State<_SingleTextPromptDialog> createState() =>
      _SingleTextPromptDialogState();
}

class _SingleTextPromptDialogState extends State<_SingleTextPromptDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = 'Please enter a title.');
      return;
    }
    Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.description),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            onSubmitted: (_) => _confirm(),
            decoration: InputDecoration(
              labelText: widget.labelText,
              errorText: _errorText,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}

class _AddWebLinkDialog extends StatefulWidget {
  const _AddWebLinkDialog();

  @override
  State<_AddWebLinkDialog> createState() => _AddWebLinkDialogState();
}

class _AddWebLinkDialogState extends State<_AddWebLinkDialog> {
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  String? _titleError;
  String? _urlError;

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    final rawUrl = _urlController.text.trim();

    String? titleError;
    String? urlError;
    String? normalizedUrl;

    if (title.isEmpty) {
      titleError = 'Please enter a title.';
    }
    try {
      normalizedUrl = StudyMaterialRepository.normalizeAndValidateUrl(rawUrl);
    } on FormatException catch (e) {
      urlError = e.message;
    }

    if (titleError != null || urlError != null) {
      setState(() {
        _titleError = titleError;
        _urlError = urlError;
      });
      return;
    }

    Navigator.pop(context, (title: title, url: normalizedUrl!));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Web Link'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Title (e.g. MIT Lecture 1)',
              errorText: _titleError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'URL (e.g. https://...)',
              errorText: _urlError,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save Link'),
        ),
      ],
    );
  }
}

class _FlashcardEditorDialog extends StatefulWidget {
  final Flashcard? existing;

  const _FlashcardEditorDialog({this.existing});

  @override
  State<_FlashcardEditorDialog> createState() => _FlashcardEditorDialogState();
}

class _FlashcardEditorDialogState extends State<_FlashcardEditorDialog> {
  late final TextEditingController _frontController;
  late final TextEditingController _backController;
  late final TextEditingController _hintController;
  String? _frontError;
  String? _backError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _frontController =
        TextEditingController(text: widget.existing?.front ?? '');
    _backController = TextEditingController(text: widget.existing?.back ?? '');
    _hintController = TextEditingController(text: widget.existing?.hint ?? '');
  }

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  void _submit() {
    final front = _frontController.text.trim();
    final back = _backController.text.trim();
    final hint = _hintController.text.trim();

    if (front.isEmpty || back.isEmpty) {
      setState(() {
        _frontError = front.isEmpty ? 'Required' : null;
        _backError = back.isEmpty ? 'Required' : null;
      });
      return;
    }

    Navigator.pop(
      context,
      (front: front, back: back, hint: hint.isEmpty ? null : hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Flashcard' : 'Add Flashcard'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _frontController,
              maxLines: 2,
              autofocus: !_isEditing,
              decoration: InputDecoration(
                labelText: 'Front (Question / Concept)',
                errorText: _frontError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _backController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Back (Answer / Explanation)',
                errorText: _backError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hintController,
              decoration: const InputDecoration(
                labelText: 'Hint (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(_isEditing ? 'Save Changes' : 'Save Card'),
        ),
      ],
    );
  }
}

