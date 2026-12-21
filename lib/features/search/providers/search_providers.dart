import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/search_result.dart';
import '../../../data/repositories/search_repository.dart';

final searchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

final searchResultsProvider =
    FutureProvider.autoDispose<List<SearchResult>>((ref) async {
  final query = ref.watch(searchQueryProvider).trim();
  if (query.isEmpty) {
    return const [];
  }

  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);

  await Future<void>.delayed(const Duration(milliseconds: 250));
  if (isDisposed) {
    return const [];
  }

  final repository = ref.watch(searchRepositoryProvider);
  final results = await repository.search(query);
  if (isDisposed) {
    return const [];
  }
  return results;
});
