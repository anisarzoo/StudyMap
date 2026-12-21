import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/subject_repository.dart';

final subjectsProvider = StreamProvider<List<Subject>>((ref) {
  final repository = ref.watch(subjectRepositoryProvider);
  return repository.watchAllSubjects();
});

final allSubjectsIncludingArchivedProvider =
    StreamProvider<List<Subject>>((ref) {
  final repository = ref.watch(subjectRepositoryProvider);
  return repository.watchAllSubjectsIncludingArchived();
});
