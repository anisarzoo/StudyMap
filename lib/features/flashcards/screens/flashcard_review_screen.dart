import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../data/repositories/topic_repository.dart';
import '../providers/flashcards_provider.dart';

class FlashcardReviewScreen extends ConsumerStatefulWidget {
  final String? topicId;
  const FlashcardReviewScreen({super.key, this.topicId});

  @override
  ConsumerState<FlashcardReviewScreen> createState() =>
      _FlashcardReviewScreenState();
}

class _FlashcardReviewScreenState extends ConsumerState<FlashcardReviewScreen> {
  // Snapshot the queue once per session so live DB updates never shift indices
  // and skip the next card after answering.
  List<Flashcard>? _sessionQueue;
  int _currentIndex = 0;
  bool _showAnswer = false;
  bool _showHint = false;
  bool _isSubmitting = false;

  Future<void> _rateCard(Flashcard card, FlashcardRating rating) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await ref.read(flashcardRepositoryProvider).reviewFlashcard(card, rating);
      if (!mounted) return;
      setState(() {
        _showAnswer = false;
        _showHint = false;
        _currentIndex++;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not save your rating. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardsAsync = widget.topicId != null
        ? ref.watch(topicFlashcardsProvider(widget.topicId!))
        : ref.watch(dueFlashcardsProvider);
    final topic = widget.topicId != null
        ? ref.watch(topicFutureProvider(widget.topicId!)).valueOrNull
        : null;

    if (_sessionQueue == null && cardsAsync.hasValue) {
      _sessionQueue = List<Flashcard>.from(cardsAsync.value!);
    }

    final queue = _sessionQueue;
    final hasCardsLeft = queue != null && _currentIndex < queue.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            Text(
              topic != null
                  ? '${topic.name} • Practice'
                  : 'Due Flashcards',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              hasCardsLeft
                  ? 'Card ${_currentIndex + 1} / ${queue.length}'
                  : 'Review Session',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 24),
          onPressed: () => context.pop(),
        ),
      ),
      body: queue == null
          ? cardsAsync.when(
              data: (_) => _buildCompleteState(),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text('Could not load flashcards. Please try again.'),
              ),
            )
          : (hasCardsLeft
              ? _buildReviewCard(queue[_currentIndex])
              : _buildCompleteState()),
    );
  }

  Widget _buildCompleteState() {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 64,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "You're all caught up!",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'No more cards to review right now.',
              style: TextStyle(
                fontSize: 16,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: () => context.pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Done',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(Flashcard card) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasHint = card.hint != null && card.hint!.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28.0),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        card.front,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (hasHint && !_showAnswer) ...[
                        const SizedBox(height: 20),
                        if (_showHint)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Hint: ${card.hint!}',
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          TextButton.icon(
                            onPressed: () => setState(() => _showHint = true),
                            icon: const Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Show Hint'),
                          ),
                      ],
                      if (_showAnswer) ...[
                        const SizedBox(height: 32),
                        Divider(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.4),
                          thickness: 1.5,
                        ),
                        const SizedBox(height: 32),
                        Text(
                          card.back,
                          style: const TextStyle(
                            fontSize: 20,
                            color: AppColors.primary,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          if (!_showAnswer)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => setState(() => _showAnswer = true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Show Answer',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            )
          else
            Row(
              children: [
                _buildRatingButton(
                  card,
                  'Again',
                  FlashcardRating.again,
                  AppColors.error,
                ),
                const SizedBox(width: 10),
                _buildRatingButton(
                  card,
                  'Hard',
                  FlashcardRating.hard,
                  AppColors.warning,
                ),
                const SizedBox(width: 10),
                _buildRatingButton(
                  card,
                  'Good',
                  FlashcardRating.good,
                  AppColors.success,
                ),
                const SizedBox(width: 10),
                _buildRatingButton(
                  card,
                  'Easy',
                  FlashcardRating.easy,
                  AppColors.info,
                ),
              ],
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildRatingButton(
    Flashcard card,
    String label,
    FlashcardRating rating,
    Color color,
  ) {
    return Expanded(
      child: Material(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _isSubmitting ? null : () => _rateCard(card, rating),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
