import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/flashcard_repository.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/topic_selection_providers.dart';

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
          const SnackBar(content: Text('Flashcard created!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Flashcard'),
        actions: [
          TextButton(
            onPressed: _selectedTopicId == null ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            const Text('Card Contents', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _frontController,
              decoration: const InputDecoration(
                labelText: 'Front (Question)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: (value) => value == null || value.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _backController,
              decoration: const InputDecoration(
                labelText: 'Back (Answer)',
                border: OutlineInputBorder(),
              ),
              maxLines: 5,
              validator: (value) => value == null || value.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _hintController,
              decoration: const InputDecoration(
                labelText: 'Hint (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            const Text('Link to Topic', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            
            // Subject Dropdown
            subjectsAsync.when(
              data: (subjects) => DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Subject', border: OutlineInputBorder()),
                initialValue: _selectedSubjectId,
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
            const SizedBox(height: 16),

            // Section Dropdown
            if (_selectedSubjectId != null)
              ref.watch(sectionsForSubjectProvider(_selectedSubjectId!)).when(
                data: (sections) => DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()),
                  initialValue: _selectedSectionId,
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
            if (_selectedSubjectId != null) const SizedBox(height: 16),

            // Topic Dropdown
            if (_selectedSectionId != null)
              ref.watch(topicsForSectionProvider(_selectedSectionId!)).when(
                data: (topics) => DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Topic', border: OutlineInputBorder()),
                  initialValue: _selectedTopicId,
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
          ],
        ),
      ),
    );
  }
}
