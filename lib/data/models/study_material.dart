import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/enums/study_material_type.dart';

part 'study_material.freezed.dart';
part 'study_material.g.dart';

@freezed
abstract class StudyMaterial with _$StudyMaterial {
  const factory StudyMaterial({
    required String id,
    required String topicId,
    required String title,
    required StudyMaterialType type,
    required String uri,
    int? fileSizeBytes,
    String? fileExtension,
    int? lastPage,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _StudyMaterial;

  factory StudyMaterial.fromJson(Map<String, dynamic> json) =>
      _$StudyMaterialFromJson(json);
}
