import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_utils.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../shared/widgets/premium_dialog.dart';

class CreateTopicDialog extends ConsumerStatefulWidget {
  final String sectionId;
  final String? parentTopicId;
  final Topic? existingTopic;

  const CreateTopicDialog({
    super.key,
    required this.sectionId,
    this.parentTopicId,
    this.existingTopic,
  });

  @override
  ConsumerState<CreateTopicDialog> createState() => _CreateTopicDialogState();
}

class _CreateTopicDialogState extends ConsumerState<CreateTopicDialog> {
  late final TextEditingController _nameController;
  bool _isLoading = false;

  bool get _isEditing => widget.existingTopic != null;
  bool get _isSubtopic => widget.parentTopicId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingTopic?.name ?? '',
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
        const SnackBar(content: Text('Please enter a topic name.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(topicRepositoryProvider);
      if (_isEditing) {
        await repository.updateTopic(
          widget.existingTopic!.copyWith(name: name),
        );
      } else {
        await repository.createTopic(
          sectionId: widget.sectionId,
          parentTopicId: widget.parentTopicId,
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
                fallback: 'Could not save topic. Please try again.',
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
    final title = _isEditing
        ? 'Rename Topic'
        : (_isSubtopic ? 'New Subtopic' : 'New Topic');
    return PremiumDialog(
      title: title,
      content: PremiumDialogTextField(
        controller: _nameController,
        labelText: _isSubtopic ? 'Subtopic Name' : 'Topic Name',
        hintText: _isSubtopic ? 'e.g., Equations of Motion' : 'e.g., Kinematics',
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
