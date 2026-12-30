import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/enums/topic_status.dart';

part 'topic.freezed.dart';
part 'topic.g.dart';

@freezed
abstract class Topic with _$Topic {
  const factory Topic({
    required String id,
    required String sectionId,
    String? parentTopicId,
    required String name,
    @Default(TopicStatus.notStarted) TopicStatus status,
    String? notes,
    required int sortOrder,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Topic;

  factory Topic.fromJson(Map<String, dynamic> json) => _$TopicFromJson(json);
}
