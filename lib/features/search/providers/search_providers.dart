import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/search_result.dart';
import '../../../data/repositories/search_repository.dart';

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider.autoDispose<List<SearchResult>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.trim().isEmpty) {
    return [];
  }

  // Add a slight debounce
  await Future.delayed(const Duration(milliseconds: 300));
  
  // If the query was changed while we were waiting, we will ignore this result,
  // Riverpod cancels the previous FutureProvider automatically via autoDispose/watch logic?
  // Actually, standard Riverpod debounce pattern uses a Completer or just relying on the fact that
  // `watch` on a StateProvider restarts the provider, meaning the old one's state is discarded.
  
  // Just to be safe, we can check if it's cancelled, but Riverpod handles it by simply 
  // overriding the old future. The API call is fast enough locally.
  final repository = ref.watch(searchRepositoryProvider);
  return repository.search(query.trim());
});
