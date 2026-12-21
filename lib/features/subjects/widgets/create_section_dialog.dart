import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_utils.dart';
import '../../../data/models/section.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../shared/widgets/premium_dialog.dart';

class CreateSectionDialog extends ConsumerStatefulWidget {
  final String subjectId;
  final Section? existingSection;

  const CreateSectionDialog({
    super.key,
    required this.subjectId,
    this.existingSection,
  });

  @override
  ConsumerState<CreateSectionDialog> createState() =>
      _CreateSectionDialogState();
}

class _CreateSectionDialogState extends ConsumerState<CreateSectionDialog> {
  late final TextEditingController _nameController;
  bool _isLoading = false;

  bool get _isEditing => widget.existingSection != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingSection?.name ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a section name.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(sectionRepositoryProvider);
      if (_isEditing) {
        await repository.updateSection(
          widget.existingSection!.copyWith(name: name),
        );
      } else {
        await repository.createSection(
          subjectId: widget.subjectId,
          name: name,
        );
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not save section. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumDialog(
      title: _isEditing ? 'Rename Section' : 'New Section',
      content: PremiumDialogTextField(
        controller: _nameController,
        labelText: 'Section Name',
        hintText: 'e.g., Mechanics',
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        PremiumDialogButton(
          text: 'Cancel',
          isPrimary: false,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PremiumDialogButton(
          text: _isEditing ? 'Save' : 'Create',
          isPrimary: true,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _submit,
        ),
      ],
    );
  }
}
