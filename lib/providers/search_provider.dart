import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/task.dart';
import '../models/project.dart';
import '../models/search_query.dart';
import 'task_list_provider.dart';
import 'project_provider.dart';
import '../services/search/task_search_service.dart';

/// Provider for the current search query
final searchQueryProvider = StateProvider<SearchQuery>((ref) {
  return const SearchQuery();
});

/// Provider for search history
final searchHistoryProvider = StateNotifierProvider<SearchHistoryNotifier, List<String>>((ref) {
  return SearchHistoryNotifier();
});

class SearchHistoryNotifier extends StateNotifier<List<String>> {
  static const String _boxName = 'search_history';
  static const int _maxHistoryItems = 10;
  
  late Box<String> _box;

  SearchHistoryNotifier() : super([]) {
    _init();
  }

  Future<void> _init() async {
    // Box should already be opened in main.dart, but we check just in case
    if (Hive.isBoxOpen(_boxName)) {
      _box = Hive.box<String>(_boxName);
    } else {
      _box = await Hive.openBox<String>(_boxName);
    }
    
    // Load history. We store items in order: [Newest, ..., Oldest]
    // Hive values returns Iterable. ToList preserves order.
    // Filter out any empty strings that might have been saved previously.
    state = _box.values.toList().cast<String>().where((s) => s.trim().isNotEmpty).toList();
  }

  Future<void> addSearch(String query) async {
    if (query.trim().isEmpty) return;
    final cleanQuery = query.trim();
    
    // Create new list to modify
    final currentList = List<String>.from(state);
    
    // Remove existing to move to top
    currentList.remove(cleanQuery);
    
    // Add to front
    currentList.insert(0, cleanQuery);
    
    // Trim to max length
    if (currentList.length > _maxHistoryItems) {
      currentList.removeRange(_maxHistoryItems, currentList.length);
    }
    
    state = currentList;
    
    // Persist: Clear and rewrite to maintain order
    await _box.clear();
    await _box.addAll(currentList);
  }

  Future<void> clearHistory() async {
    state = [];
    await _box.clear();
  }
  
  Future<void> removeSearch(String query) async {
    final currentList = List<String>.from(state);
    currentList.remove(query);
    state = currentList;
    
    await _box.clear();
    await _box.addAll(currentList);
  }
}

/// Provider for search results
final searchResultsProvider = Provider<List<Task>>((ref) {
  final searchQuery = ref.watch(searchQueryProvider);
  final allTasks = ref.watch(taskListProvider).state.tasks;
  final searchService = ref.watch(taskSearchServiceProvider);

  // If no query, return empty list (or all tasks if that's the desired behavior, 
  // but typically search results only show when searching).
  // The UI will handle showing "All Tasks" vs "Search Results".
  // This provider specifically returns MATCHING tasks.
  
  if (searchQuery.isEmpty) {
    return []; 
  }

  return searchService.search(allTasks, searchQuery.query);
});

/// Provider for extracting all unique tags from tasks
/// Used for smart tag suggestions in search
final activeTagsProvider = Provider<List<String>>((ref) {
  final allTasks = ref.watch(taskListProvider).state.tasks;
  
  // Extract all tags from all tasks
  final allTags = <String>{};
  for (final task in allTasks) {
    allTags.addAll(task.tags);
  }
  
  // Return sorted list for consistent ordering
  final sortedTags = allTags.toList()..sort();
  return sortedTags;
});

/// Provider for getting projects that have associated tasks
/// Used for smart project suggestions in search
final activeProjectsWithTasksProvider = Provider<List<Project>>((ref) {
  final projectsAsync = ref.watch(projectListProvider);
  final allTasks = ref.watch(taskListProvider).state.tasks;
  
  return projectsAsync.when(
    data: (projects) {
      // Get project IDs that have tasks
      final projectIdsWithTasks = allTasks
          .map((task) => task.projectId)
          .where((id) => id != null)
          .toSet();
      
      // Filter projects to only those with tasks
      return projects
          .where((project) => projectIdsWithTasks.contains(project.id))
          .toList();
    },
    loading: () => [],
    error: (_, _) => [],
  );
});
