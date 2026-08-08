import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/flashcard_repository.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/topic_selection_providers.dart';
import '../../../app/theme/app_colors.dart';

class CreateFlashcardScreen extends ConsumerStatefulWidget {
  const CreateFlashcardScreen({super.key});

  @override
  ConsumerState<CreateFlashcardScreen> createState() => _CreateFlashcardScreenState();
}

class _CreateFlashcardScreenState extends ConsumerState<CreateFlashcardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _frontController = TextEditingController();
  final _backController = TextEditingController();
  final _hintController = TextEditingController();
  
  String? _selectedSubjectId;
  String? _selectedSectionId;
  String? _selectedTopicId;

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  void _save() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedTopicId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a topic.')),
        );
        return;
      }

      await ref.read(flashcardRepositoryProvider).createFlashcard(
        topicId: _selectedTopicId!, 
        front: _frontController.text, 
        back: _backController.text,
        hint: _hintController.text.isNotEmpty ? _hintController.text : null,
      );
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashcard created successfully!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('New Flashcard', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Card Contents', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _frontController,
                label: 'Front (Question)',
                hint: 'What is displacement?',
                maxLines: 3,
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _backController,
                label: 'Back (Answer)',
                hint: 'Change in position of an object...',
                maxLines: 5,
                validator: (value) => value == null || value.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _hintController,
                label: 'Hint (Optional)',
                hint: 'Think about vectors...',
              ),
              const SizedBox(height: 40),
              const Text('Link to Topic', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
              const SizedBox(height: 24),
              
              // Subject Dropdown
              subjectsAsync.when(
                data: (subjects) => _buildDropdown(
                  label: 'Subject',
                  value: _selectedSubjectId,
                  items: subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedSubjectId = val;
                      _selectedSectionId = null;
                      _selectedTopicId = null;
                    });
                  },
                ),
                loading: () => const CircularProgressIndicator(),
                error: (err, stack) => const Text('Failed to load subjects'),
              ),
              const SizedBox(height: 20),

              // Section Dropdown
              if (_selectedSubjectId != null)
                ref.watch(sectionsForSubjectProvider(_selectedSubjectId!)).when(
                  data: (sections) => _buildDropdown(
                    label: 'Section',
                    value: _selectedSectionId,
                    items: sections.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedSectionId = val;
                        _selectedTopicId = null;
                      });
                    },
                  ),
                  loading: () => const CircularProgressIndicator(),
                  error: (err, stack) => const Text('Failed to load sections'),
                ),
              if (_selectedSubjectId != null) const SizedBox(height: 20),

              // Topic Dropdown
              if (_selectedSectionId != null)
                ref.watch(topicsForSectionProvider(_selectedSectionId!)).when(
                  data: (topics) => _buildDropdown(
                    label: 'Topic',
                    value: _selectedTopicId,
                    items: topics.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedTopicId = val;
                      });
                    },
                  ),
                  loading: () => const CircularProgressIndicator(),
                  error: (err, stack) => const Text('Failed to load topics'),
                ),
              
              const SizedBox(height: 48),
              
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selectedTopicId == null ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(vertical: 20.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: const Text('Create Flashcard', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black54)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            filled: true,
            fillColor: Colors.grey.shade50,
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
              borderSide: BorderSide(color: Colors.red.shade300, width: 1),
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black54)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
          icon: const Icon(Icons.expand_more_rounded, color: Colors.black54),
        ),
      ],
    );
  }
}
