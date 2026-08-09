import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/premium_dialog.dart';

class CreateTopicDialog extends ConsumerStatefulWidget {
  final String sectionId;
  const CreateTopicDialog({super.key, required this.sectionId});

  @override
  ConsumerState<CreateTopicDialog> createState() => _CreateTopicDialogState();
}

class _CreateTopicDialogState extends ConsumerState<CreateTopicDialog> {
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
      final repository = ref.read(topicRepositoryProvider);
      await repository.createTopic(
        sectionId: widget.sectionId,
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
      title: 'New Topic',
      content: PremiumDialogTextField(
        controller: _nameController,
        labelText: 'Topic Name',
        hintText: 'e.g., Kinematics',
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
