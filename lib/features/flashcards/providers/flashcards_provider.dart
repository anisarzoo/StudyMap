import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/repositories/flashcard_repository.dart';
import '../../../core/enums/flashcard_status.dart';

final dueFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchDueFlashcards();
});

final newFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.newCard);
});

final learningFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.learning);
});

final masteredFlashcardsProvider = StreamProvider<List<Flashcard>>((ref) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsByStatus(FlashcardStatus.mastered);
});

final topicFlashcardsProvider = StreamProvider.family<List<Flashcard>, String>((ref, topicId) {
  final repo = ref.watch(flashcardRepositoryProvider);
  return repo.watchFlashcardsForTopic(topicId);
});
