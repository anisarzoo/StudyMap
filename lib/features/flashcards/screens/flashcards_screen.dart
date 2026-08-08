import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/flashcards_provider.dart';

class FlashcardsScreen extends ConsumerWidget {
  const FlashcardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueCardsAsync = ref.watch(dueFlashcardsProvider);
    final newCardsAsync = ref.watch(newFlashcardsProvider);
    final learningCardsAsync = ref.watch(learningFlashcardsProvider);
    final masteredCardsAsync = ref.watch(masteredFlashcardsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcards'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildStatCard(
            context,
            title: 'Due Today',
            value: dueCardsAsync.value?.length.toString() ?? '-',
            color: Theme.of(context).colorScheme.primary,
            textColor: Theme.of(context).colorScheme.onPrimary,
            onTap: dueCardsAsync.value?.isNotEmpty == true
                ? () => context.go('/more/flashcards/review')
                : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  title: 'New',
                  value: newCardsAsync.value?.length.toString() ?? '-',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  context,
                  title: 'Learning',
                  value: learningCardsAsync.value?.length.toString() ?? '-',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  context,
                  title: 'Mastered',
                  value: masteredCardsAsync.value?.length.toString() ?? '-',
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Open Create Flashcard Dialog
          context.go('/more/flashcards/create');
        },
        icon: const Icon(Icons.add),
        label: const Text('New Card'),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    Color? color,
    Color? textColor,
    VoidCallback? onTap,
  }) {
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: textColor,
                    ),
              ),
              if (onTap != null) ...[
                const SizedBox(height: 16),
                const Text('START REVIEW', style: TextStyle(fontWeight: FontWeight.bold)),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
