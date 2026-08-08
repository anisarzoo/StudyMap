import 'package:freezed_annotation/freezed_annotation.dart';

part 'section.freezed.dart';
part 'section.g.dart';

@freezed
abstract class Section with _$Section {
  const factory Section({
    required String id,
    required String subjectId,
    required String name,
    required int sortOrder,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Section;

  factory Section.fromJson(Map<String, dynamic> json) => _$SectionFromJson(json);
}
