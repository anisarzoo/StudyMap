import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/section_provider.dart';
import '../providers/topic_provider.dart';
import '../../../data/models/section.dart';
import '../widgets/create_section_dialog.dart';
import '../../topics/widgets/create_topic_dialog.dart';

class SubjectDetailScreen extends ConsumerWidget {
  final String subjectId;
  const SubjectDetailScreen({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider(subjectId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subject Details'),
      ),
      body: sectionsAsync.when(
        data: (sections) {
          if (sections.isEmpty) {
            return const Center(child: Text('No sections yet.'));
          }
          return ListView.builder(
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final section = sections[index];
              return _SectionCard(section: section);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => CreateSectionDialog(subjectId: subjectId),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _SectionCard extends ConsumerWidget {
  final Section section;

  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicsAsync = ref.watch(topicsProvider(section.id));

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              section.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const Divider(height: 1),
          topicsAsync.when(
            data: (topics) {
              if (topics.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('No topics in this section.'),
                );
              }
              return Column(
                children: topics.map((topic) => ListTile(
                  title: Text(topic.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    context.go('/subjects/${section.subjectId}/topics/${topic.id}');
                  },
                )).toList(),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
            error: (error, stack) => Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Error: $error'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => CreateTopicDialog(sectionId: section.id),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Topic'),
            ),
          ),
        ],
      ),
    );
  }
}
