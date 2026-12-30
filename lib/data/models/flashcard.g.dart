// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'flashcard.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Flashcard _$FlashcardFromJson(Map<String, dynamic> json) => _Flashcard(
  id: json['id'] as String,
  topicId: json['topicId'] as String,
  front: json['front'] as String,
  back: json['back'] as String,
  hint: json['hint'] as String?,
  status:
      $enumDecodeNullable(_$FlashcardStatusEnumMap, json['status']) ??
      FlashcardStatus.newCard,
  dueAt: DateTime.parse(json['dueAt'] as String),
  reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
  correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
  incorrectCount: (json['incorrectCount'] as num?)?.toInt() ?? 0,
  easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
  intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 0,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$FlashcardToJson(_Flashcard instance) =>
    <String, dynamic>{
      'id': instance.id,
      'topicId': instance.topicId,
      'front': instance.front,
      'back': instance.back,
      'hint': instance.hint,
      'status': _$FlashcardStatusEnumMap[instance.status]!,
      'dueAt': instance.dueAt.toIso8601String(),
      'reviewCount': instance.reviewCount,
      'correctCount': instance.correctCount,
      'incorrectCount': instance.incorrectCount,
      'easeFactor': instance.easeFactor,
      'intervalDays': instance.intervalDays,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$FlashcardStatusEnumMap = {
  FlashcardStatus.newCard: 'newCard',
  FlashcardStatus.learning: 'learning',
  FlashcardStatus.review: 'review',
  FlashcardStatus.mastered: 'mastered',
};
