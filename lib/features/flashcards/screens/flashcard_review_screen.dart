import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/flashcard.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../providers/flashcards_provider.dart';

class FlashcardReviewScreen extends ConsumerStatefulWidget {
  const FlashcardReviewScreen({super.key});

  @override
  ConsumerState<FlashcardReviewScreen> createState() => _FlashcardReviewScreenState();
}

class _FlashcardReviewScreenState extends ConsumerState<FlashcardReviewScreen> {
  bool _showAnswer = false;
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final dueCardsAsync = ref.watch(dueFlashcardsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Session'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
      ),
      body: dueCardsAsync.when(
        data: (cards) {
          if (cards.isEmpty || _currentIndex >= cards.length) {
            return _buildCompleteState();
          }

          final card = cards[_currentIndex];
          return _buildReviewCard(card);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, stack) => const Center(child: Text('Error loading flashcards')),
      ),
    );
  }

  Widget _buildCompleteState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            "You're all caught up!",
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => context.pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Flashcard card) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      card.front,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    if (_showAnswer) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.0),
                        child: Divider(),
                      ),
                      Text(
                        card.back,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          if (!_showAnswer)
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _showAnswer = true;
                });
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16.0),
              ),
              child: const Text('Show Answer'),
            )
          else
            Row(
              children: [
                _buildRatingButton('Again', FlashcardRating.again, Colors.red),
                const SizedBox(width: 8),
                _buildRatingButton('Hard', FlashcardRating.hard, Colors.orange),
                const SizedBox(width: 8),
                _buildRatingButton('Good', FlashcardRating.good, Colors.green),
                const SizedBox(width: 8),
                _buildRatingButton('Easy', FlashcardRating.easy, Colors.blue),
              ],
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildRatingButton(String label, FlashcardRating rating, Color color) {
    return Expanded(
      child: OutlinedButton(
        onPressed: () async {
          final cards = ref.read(dueFlashcardsProvider).value;
          if (cards != null && _currentIndex < cards.length) {
            final card = cards[_currentIndex];
            await ref.read(flashcardRepositoryProvider).reviewFlashcard(card, rating);
            setState(() {
              _showAnswer = false;
              _currentIndex++;
            });
          }
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color),
          padding: const EdgeInsets.symmetric(vertical: 16.0),
        ),
        child: Text(label),
      ),
    );
  }
}
