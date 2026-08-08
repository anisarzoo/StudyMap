import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/flashcard_repository.dart';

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
  
  // TODO: Select Topic logic
  final String _mockTopicId = 'some-topic-id'; // In a real app we need a topic selector here.

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  void _save() async {
    if (_formKey.currentState?.validate() ?? false) {
      await ref.read(flashcardRepositoryProvider).createFlashcard(
        topicId: _mockTopicId, 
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Flashcard'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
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
          ],
        ),
      ),
    );
  }
}
