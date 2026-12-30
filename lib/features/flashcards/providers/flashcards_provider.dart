import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/flashcard_status.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/repositories/flashcard_repository.dart';

final dueFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  final now =
      ref.watch(currentMinuteTickProvider).valueOrNull ?? DateTime.now();
  return repo.watchDueFlashcards(asOf: now);
});

final newFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.newCard);
});

final learningFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.learning);
});

final reviewFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.review);
});

final masteredFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.mastered);
});

final allActiveFlashcardsWithContextProvider =
    StreamProvider<List<FlashcardWithContext>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchAllActiveFlashcardsWithContext();
});

final topicFlashcardsProvider = StreamProvider.family<List<Flashcard>, String>((
  ref,
  topicId,
) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsForTopic(topicId);
});
