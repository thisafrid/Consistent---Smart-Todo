import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/task.dart';
import '../../models/search_query.dart';
import '../../providers/search_provider.dart';
import '../../providers/task_list_provider.dart';
import '../../screens/home/task_item.dart';
import '../empty_state_widget.dart';
import 'recent_searches.dart';

class SearchResultsList extends ConsumerWidget {
  const SearchResultsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final query = ref.watch(searchQueryProvider);
    
    // If no query, show recent searches
    if (query.query.isEmpty) {
      return const RecentSearches();
    }

    final results = ref.watch(searchResultsProvider);

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 100),
          child: EmptyStateWidget.searchNoResults(
            query: query.query,
            onClearSearch: () {
              ref.read(searchQueryProvider.notifier).state = const SearchQuery();
            },
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Result count header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            '${results.length} ${results.length == 1 ? 'task' : 'tasks'} found',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            cacheExtent: 500, // Pre-render items outside viewport for smoother scrolling
            itemCount: results.length,
            itemBuilder: (context, index) {
              final task = results[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TaskItem(
                  task: task,
                  isFlat: false, 
                  highlightQuery: query.query,
                  onToggle: () {
                    ref.read(taskListProvider).toggleComplete(task.id);
                  },
                  onDelete: () {
                    ref.read(taskListProvider).removeTask(task.id);
                  },
                  onTap: () {
                    // Navigate to details if needed, or just expand
                    // For now let's assume standard behavior is opening details
                    // But TaskItem tap is handled?
                    // TaskItem's onTap usually opens details.
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
