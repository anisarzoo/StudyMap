import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../shared/widgets/custom_dropdown.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/topic_selection_providers.dart';

class CreateFlashcardScreen extends ConsumerStatefulWidget {
  const CreateFlashcardScreen({super.key});

  @override
  ConsumerState<CreateFlashcardScreen> createState() =>
      _CreateFlashcardScreenState();
}

class _CreateFlashcardScreenState extends ConsumerState<CreateFlashcardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _frontController = TextEditingController();
  final _backController = TextEditingController();
  final _hintController = TextEditingController();

  String? _selectedSubjectId;
  String? _selectedSectionId;
  String? _selectedTopicId;
  bool _isSaving = false;

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedTopicId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a topic.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final hint = _hintController.text.trim();
      await ref.read(flashcardRepositoryProvider).createFlashcard(
            topicId: _selectedTopicId!,
            front: _frontController.text.trim(),
            back: _backController.text.trim(),
            hint: hint.isNotEmpty ? hint : null,
          );
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashcard created successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not create flashcard. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'New Flashcard',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Card Contents',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _frontController,
                label: 'Front (Question)',
                hint: 'What is displacement?',
                maxLines: 3,
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _backController,
                label: 'Back (Answer)',
                hint: 'Change in position of an object...',
                maxLines: 5,
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _hintController,
                label: 'Hint (Optional)',
                hint: 'Think about vectors...',
              ),
              const SizedBox(height: 40),
              const Text(
                'Link to Topic',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 24),
              subjectsAsync.when(
                data: (subjects) => _buildDropdown(
                  label: 'Subject',
                  hint: 'Select Subject',
                  emptyMessage: 'No subjects yet. Create one first.',
                  value: _selectedSubjectId,
                  items: subjects
                      .map((s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedSubjectId = val;
                      _selectedSectionId = null;
                      _selectedTopicId = null;
                    });
                  },
                ),
                loading: () => const CircularProgressIndicator(),
                error: (_, _) => const Text('Failed to load subjects.'),
              ),
              const SizedBox(height: 20),
              if (_selectedSubjectId != null)
                ref
                    .watch(sectionsForSubjectProvider(_selectedSubjectId!))
                    .when(
                      data: (sections) => _buildDropdown(
                        label: 'Section',
                        hint: 'Select Section',
                        emptyMessage: 'No sections in this subject yet.',
                        value: _selectedSectionId,
                        items: sections
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedSectionId = val;
                            _selectedTopicId = null;
                          });
                        },
                      ),
                      loading: () => const CircularProgressIndicator(),
                      error: (_, _) => const Text('Failed to load sections.'),
                    ),
              if (_selectedSubjectId != null) const SizedBox(height: 20),
              if (_selectedSectionId != null)
                ref
                    .watch(topicsForSectionProvider(_selectedSectionId!))
                    .when(
                      data: (topics) => _buildDropdown(
                        label: 'Topic',
                        hint: 'Select Topic',
                        emptyMessage: 'No topics in this section yet.',
                        value: _selectedTopicId,
                        items: topics
                            .map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(t.name),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() => _selectedTopicId = val);
                        },
                      ),
                      loading: () => const CircularProgressIndicator(),
                      error: (_, _) => const Text('Failed to load topics.'),
                    ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      (_selectedTopicId == null || _isSaving) ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: colorScheme.surfaceContainerHighest,
                    disabledForegroundColor:
                        colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                    padding: const EdgeInsets.symmetric(vertical: 20.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Create Flashcard',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
            filled: true,
            fillColor:
                colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            contentPadding: const EdgeInsets.all(20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.error, width: 1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required String emptyMessage,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        CustomDropdownFormField<String>(
          value: value,
          hint: hint,
          emptyMessage: emptyMessage,
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
