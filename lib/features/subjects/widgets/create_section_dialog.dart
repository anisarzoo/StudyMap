import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../shared/widgets/premium_dialog.dart';


class CreateSectionDialog extends ConsumerStatefulWidget {
  final String subjectId;
  const CreateSectionDialog({super.key, required this.subjectId});

  @override
  ConsumerState<CreateSectionDialog> createState() => _CreateSectionDialogState();
}

class _CreateSectionDialogState extends ConsumerState<CreateSectionDialog> {
  final _nameController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _isLoading = true);
    
    try {
      final repository = ref.read(sectionRepositoryProvider);
      await repository.createSection(
        subjectId: widget.subjectId,
        name: name,
        sortOrder: 0,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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
      title: 'New Section',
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
          text: 'Create',
          isPrimary: true,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _submit,
        ),
      ],
    );
  }
}
