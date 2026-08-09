import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:flutter/material.dart';

part 'subject.freezed.dart';
part 'subject.g.dart';

@freezed
abstract class Subject with _$Subject {
  const factory Subject({
    required String id,
    required String name,
    required int colorIndex,
    required String iconName,
    required int sortOrder,
    @Default(false) bool isArchived,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Subject;

  factory Subject.fromJson(Map<String, dynamic> json) => _$SubjectFromJson(json);
}

extension SubjectX on Subject {
  IconData get displayIcon {
    switch (iconName) {
      case 'science': return Icons.science_rounded;
      case 'calculate': return Icons.calculate_rounded;
      case 'history_edu': return Icons.history_edu_rounded;
      case 'language': return Icons.language_rounded;
      case 'computer': return Icons.computer_rounded;
      default: return Icons.book_rounded;
    }
  }

  Color get displayColor {
    final colors = [
      Colors.indigo.shade400,
      Colors.teal.shade400,
      Colors.green.shade400,
      Colors.orange.shade400,
      Colors.red.shade400,
    ];
    return colors[colorIndex % colors.length];
  }
}
