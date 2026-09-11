import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/flashcard.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../providers/flashcards_provider.dart';
import '../../../app/theme/app_colors.dart';

class FlashcardReviewScreen extends ConsumerStatefulWidget {
  final String? topicId;
  const FlashcardReviewScreen({super.key, this.topicId});

  @override
  ConsumerState<FlashcardReviewScreen> createState() => _FlashcardReviewScreenState();
}

class _FlashcardReviewScreenState extends ConsumerState<FlashcardReviewScreen> {
  bool _showAnswer = false;
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final cardsAsync = widget.topicId != null
        ? ref.watch(topicFlashcardsProvider(widget.topicId!))
        : ref.watch(dueFlashcardsProvider);
    final topic = widget.topicId != null
        ? ref.watch(topicFutureProvider(widget.topicId!)).valueOrNull
        : null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            if (topic != null)
              Text(
                topic.name,
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            cardsAsync.when(
              data: (cards) {
                if (cards.isEmpty || _currentIndex >= cards.length) {
                  return const Text('Review Session', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16));
                }
                return Text('Card ${_currentIndex + 1} / ${cards.length}', 
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16));
              },
              loading: () => const Text('Review Session', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              error: (_, stack) => const Text('Review Session', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 24),
          onPressed: () => context.pop(),
        ),
      ),
      body: cardsAsync.when(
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
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle_rounded, color: Colors.green.shade400, size: 64),
          ),
          const SizedBox(height: 24),
          const Text(
            "You're all caught up!",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "No more cards to review right now.",
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 48),
          ElevatedButton(
            onPressed: () => context.pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: Text('Done', style: TextStyle(color: Theme.of(context).colorScheme.surface, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Flashcard card) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    card.front,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  if (_showAnswer) ...[
                    const SizedBox(height: 32),
                    Divider(color: Colors.grey.shade200, thickness: 2),
                    const SizedBox(height: 32),
                    Text(
                      card.back,
                      style: TextStyle(fontSize: 20, color: AppColors.primary, height: 1.4, fontWeight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 48),
          
          if (!_showAnswer)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _showAnswer = true;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
                child: Text('Show Answer', style: TextStyle(color: Theme.of(context).colorScheme.surface, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            )
          else
            Row(
              children: [
                _buildRatingButton('Again', FlashcardRating.again, Colors.red.shade400),
                const SizedBox(width: 12),
                _buildRatingButton('Hard', FlashcardRating.hard, Colors.orange.shade400),
                const SizedBox(width: 12),
                _buildRatingButton('Good', FlashcardRating.good, Colors.green.shade400),
                const SizedBox(width: 12),
                _buildRatingButton('Easy', FlashcardRating.easy, Colors.blue.shade400),
              ],
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildRatingButton(String label, FlashcardRating rating, Color color) {
    return Expanded(
      child: GestureDetector(
        onTap: () async {
          final cards = widget.topicId != null
              ? ref.read(topicFlashcardsProvider(widget.topicId!)).value
              : ref.read(dueFlashcardsProvider).value;
          if (cards != null && _currentIndex < cards.length) {
            final card = cards[_currentIndex];
            await ref.read(flashcardRepositoryProvider).reviewFlashcard(card, rating);
            setState(() {
              _showAnswer = false;
              _currentIndex++;
            });
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ),
      ),
    );
  }
}
