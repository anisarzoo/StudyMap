import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/search_result.dart';
import '../../../shared/widgets/app_ui.dart';
import '../providers/search_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final resultsAsync = ref.watch(searchResultsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchController,
          focusNode: _focusNode,
          decoration: InputDecoration(
            hintText: 'Search subjects, topics, notes, cards...',
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            hintStyle: TextStyle(color: scheme.onSurfaceVariant),
          ),
          style: const TextStyle(fontSize: 16),
          onChanged: (val) {
            ref.read(searchQueryProvider.notifier).state = val;
          },
        ),
        actions: [
          if (query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Clear search',
              onPressed: () {
                _searchController.clear();
                ref.read(searchQueryProvider.notifier).state = '';
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: scheme.outlineVariant),
        ),
      ),
      body: query.trim().isEmpty
          ? const AppEmptyState(
              icon: Icons.search_rounded,
              title: 'Search your study map',
              message: 'Jump to any subject, section, topic, note, or flashcard.',
            )
          : resultsAsync.when(
              data: (results) {
                if (results.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matches found',
                    message: 'Nothing matched "${query.trim()}".',
                  );
                }
                return _buildResultsList(context, results);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Search failed',
                message: 'Please try again in a moment.',
              ),
            ),
    );
  }

  Widget _buildResultsList(BuildContext context, List<SearchResult> results) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        indent: 56,
        color: scheme.outlineVariant,
      ),
      itemBuilder: (context, index) {
        final result = results[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 6,
          ),
          leading: Icon(
            _iconForType(result.type),
            color: scheme.onSurfaceVariant,
            size: 21,
          ),
          title: Text(
            result.title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.subtitle != null) ...[
                Text(
                  result.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                result.hierarchyPath,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          onTap: () {
            switch (result.type) {
              case SearchResultType.subject:
                context.push('/subjects/${result.id}');
                break;
              case SearchResultType.section:
                context.push(
                  '/subjects/${result.parentId}/sections/${result.id}',
                );
                break;
              case SearchResultType.topic:
                context.push('/topics/${result.id}');
                break;
              case SearchResultType.flashcard:
                context.push('/topics/${result.parentId}');
                break;
            }
          },
        );
      },
    );
  }

  IconData _iconForType(SearchResultType type) {
    switch (type) {
      case SearchResultType.subject:
        return Icons.book_outlined;
      case SearchResultType.section:
        return Icons.folder_outlined;
      case SearchResultType.topic:
        return Icons.article_outlined;
      case SearchResultType.flashcard:
        return Icons.style_outlined;
    }
  }
}
