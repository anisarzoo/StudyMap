import 'package:freezed_annotation/freezed_annotation.dart';

part 'search_result.freezed.dart';

enum SearchResultType { subject, section, topic, flashcard }

@freezed
abstract class SearchResult with _$SearchResult {
  const factory SearchResult({
    required String id,
    required SearchResultType type,
    required String title,
    String? subtitle,
    required String hierarchyPath,
    required String parentId,
  }) = _SearchResult;
}
