import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fuzzy/fuzzy.dart';

import '../../models/task.dart';

final taskSearchServiceProvider = Provider<TaskSearchService>((ref) {
  return TaskSearchService();
});

/// Service for performing fuzzy search on tasks
/// 
/// Search algorithm prioritizes results in the following order:
/// 1. **Special Syntax Filters**: priority:high, tag:work, due:today
/// 2. **Fuzzy Matching**: Matches across title (highest weight), description, and tags
/// 3. **Relevance Scoring**: Results sorted by best match score
/// 
/// Fuzzy matching uses these weights:
/// - Title: 3.0 (highest priority)
/// - Description: 1.5 (medium priority)  
/// - Tags: 1.0 (lower priority)
class TaskSearchService {
  /// Search tasks using fuzzy matching and advanced syntax logic
  /// 
  /// Returns tasks sorted by relevance with title matches appearing first
  List<Task> search(List<Task> tasks, String query) {
    if (query.trim().isEmpty) return tasks;

    // 1. Parse Syntax Filters
    var filteredTasks = List<Task>.from(tasks);
    String remainingQuery = query;

    // Filter by Priority (priority:high)
    final priorityMatch = RegExp(r'priority:(\w+)', caseSensitive: false).firstMatch(remainingQuery);
    if (priorityMatch != null) {
      final priorityStr = priorityMatch.group(1)?.toLowerCase();
      if (priorityStr != null) {
        filteredTasks = filteredTasks.where((t) => t.priority.name == priorityStr).toList();
        remainingQuery = remainingQuery.replaceAll(priorityMatch.group(0)!, '');
      }
    }

    // Filter by Tag (tag:work or #work)
    final tagMatches = RegExp(r'(?:tag:|#)(\w+)', caseSensitive: false).allMatches(remainingQuery);
    for (final match in tagMatches) {
      final tag = match.group(1)?.toLowerCase();
      if (tag != null) {
        filteredTasks = filteredTasks.where((t) => t.tags.any((taskTag) => taskTag.toLowerCase() == tag)).toList();
        remainingQuery = remainingQuery.replaceAll(match.group(0)!, '');
      }
    }

    // Filter by Due Date (due:today/tomorrow/overdue)
    final dueMatch = RegExp(r'due:(\w+)', caseSensitive: false).firstMatch(remainingQuery);
    if (dueMatch != null) {
      final dueStr = dueMatch.group(1)?.toLowerCase();
      if (dueStr != null) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        
        filteredTasks = filteredTasks.where((t) {
           if (t.dueDate == null) return false;
           final taskDate = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
           
           if (dueStr == 'today') {
             return taskDate.isAtSameMomentAs(today);
           } else if (dueStr == 'tomorrow') {
             return taskDate.isAtSameMomentAs(today.add(const Duration(days: 1)));
           } else if (dueStr == 'overdue') {
             return t.isOverdue;
           }
           return true; 
        }).toList();
        remainingQuery = remainingQuery.replaceAll(dueMatch.group(0)!, '');
      }
    }

    // Clean up remaining query
    remainingQuery = remainingQuery.trim().replaceAll(RegExp(r'\s+'), ' ');

    // 2. Fuzzy Search on Remaining Text
    if (remainingQuery.isEmpty) {
      return filteredTasks;
    }

    // Fuzzy search with weighted priorities:
    // - Title matches are 3x more important than tags
    // - Description matches are 1.5x more important than tags
    // - Lower threshold (0.35) allows for better typo tolerance
    final fuse = Fuzzy<Task>(
      filteredTasks,
      options: FuzzyOptions(
        keys: [
          WeightedKey(name: 'title', getter: (t) => t.title, weight: 3.0),
          WeightedKey(name: 'description', getter: (t) => t.description ?? '', weight: 1.5),
          WeightedKey(name: 'tags', getter: (t) => t.tags.join(' '), weight: 1.0),
        ],
        shouldSort: true, // Sort by best match score
        threshold: 0.35, // Lower = more fuzzy, better for typos
      ),
    );

    final result = fuse.search(remainingQuery);
    // Results are already sorted by relevance score (best matches first)
    return result.map((r) => r.item).toList();
  }
}
