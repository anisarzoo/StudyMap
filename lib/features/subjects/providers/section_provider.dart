import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/section.dart';
import '../../../data/repositories/section_repository.dart';

final sectionsProvider = StreamProvider.family<List<Section>, String>((ref, subjectId) {
  final repository = ref.watch(sectionRepositoryProvider);
  return repository.watchSectionsForSubject(subjectId);
});
