import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/enums/flashcard_status.dart';

part 'flashcard.freezed.dart';
part 'flashcard.g.dart';

@freezed
abstract class Flashcard with _$Flashcard {
  const factory Flashcard({
    required String id,
    required String topicId,
    required String front,
    required String back,
    String? hint,
    @Default(FlashcardStatus.newCard) FlashcardStatus status,
    required DateTime dueAt,
    @Default(0) int reviewCount,
    @Default(0) int correctCount,
    @Default(0) int incorrectCount,
    @Default(2.5) double easeFactor,
    @Default(0) int intervalDays,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Flashcard;

  factory Flashcard.fromJson(Map<String, dynamic> json) =>
      _$FlashcardFromJson(json);
}
