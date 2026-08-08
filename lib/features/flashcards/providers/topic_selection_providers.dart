import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/section.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/topic_repository.dart';

final sectionsForSubjectProvider = StreamProvider.family<List<Section>, String>((ref, subjectId) {
  final repo = ref.watch(sectionRepositoryProvider);
  return repo.watchSectionsForSubject(subjectId);
});

final topicsForSectionProvider = StreamProvider.family<List<Topic>, String>((ref, sectionId) {
  final repo = ref.watch(topicRepositoryProvider);
  return repo.watchTopicsForSection(sectionId);
});
