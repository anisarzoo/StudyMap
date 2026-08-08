import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/topic.dart';
import '../../../data/repositories/topic_repository.dart';

final topicsProvider = StreamProvider.family<List<Topic>, String>((ref, sectionId) {
  final repository = ref.watch(topicRepositoryProvider);
  return repository.watchTopicsForSection(sectionId);
});
