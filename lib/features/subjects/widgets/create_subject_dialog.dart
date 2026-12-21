import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';
import '../../../shared/widgets/premium_dialog.dart';

class CreateSubjectDialog extends ConsumerStatefulWidget {
  final Subject? existingSubject;

  const CreateSubjectDialog({super.key, this.existingSubject});

  @override
  ConsumerState<CreateSubjectDialog> createState() =>
      _CreateSubjectDialogState();
}

class _CreateSubjectDialogState extends ConsumerState<CreateSubjectDialog> {
  late final TextEditingController _nameController;
  late int _colorIndex;
  late String _iconName;
  bool _isLoading = false;

  bool get _isEditing => widget.existingSubject != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingSubject?.name ?? '',
    );
    _colorIndex = widget.existingSubject?.colorIndex ?? 0;
    _iconName = widget.existingSubject?.iconName ?? 'book';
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
        const SnackBar(content: Text('Please enter a subject name.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(subjectRepositoryProvider);
      if (_isEditing) {
        await repository.updateSubject(
          widget.existingSubject!.copyWith(
            name: name,
            colorIndex: _colorIndex,
            iconName: _iconName,
          ),
        );
      } else {
        await repository.createSubject(
          name: name,
          colorIndex: _colorIndex,
          iconName: _iconName,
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
                fallback: 'Could not save subject. Please try again.',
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
      title: _isEditing ? 'Edit Subject' : 'New Subject',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumDialogTextField(
            controller: _nameController,
            labelText: 'Subject Name',
            hintText: 'e.g., Physics',
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 20),
          Text(
            'Color',
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(AppColors.subjectColors.length, (index) {
              final color = AppColors.subjectColors[index];
              final isSelected = _colorIndex == index;
              return InkWell(
                onTap: () => setState(() => _colorIndex = index),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 2.5,
                          )
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : null,
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Text(
            'Icon',
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SubjectX.availableIconNames.map((name) {
              final isSelected = _iconName == name;
              return InkWell(
                onTap: () => setState(() => _iconName = name),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    SubjectX.iconForName(name),
                    color: isSelected
                        ? AppColors.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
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
