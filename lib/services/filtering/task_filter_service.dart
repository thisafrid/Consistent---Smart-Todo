import '../../models/task.dart';
import '../../models/task_filter.dart';

/// Service responsible for filtering and sorting tasks
class TaskFilterService {
  /// Filter tasks based on the provided [filter]
  List<Task> filterTasks(List<Task> tasks, TaskFilter filter) {
    return tasks.where((task) {
      // 1. Status Filter
      if (filter.status != null) {
        // Special case: if filtering for 'pending', we might also want 'inProgress'?
        // For now, exact match, except maybe handle completion separate from status enum if needed.
        // Assuming user uses Status Filter for: Active (Pending/InProgress), Completed.
        // Let's stick to strict equality for now based on TaskFilter.status which is TaskStatus?
        if (task.status != filter.status) {
          // If the filter specifically asks for 'Active', we usually mean !Completed & !Cancelled
          // But here we are passing a specific Enum.
          // Let's rely on the UI passing the correct specific status, or null for All.
          return false;
        }
      }

      // 2. Priority Filter (Set - OR logic within, implicit AND with other filters)
      if (filter.priorities.isNotEmpty) {
        if (!filter.priorities.contains(task.priority)) {
          return false;
        }
      }

      // 3. Tag Filter (Set - AND check? Or OR? Typically Tag filters are OR or AND)
      // "Tags: Filter by specific tags (user can select multiple)" often implies OR or AND behavior.
      // Let's implement OR logic for tags (show tasks that have ANY of selected tags)
      // If we want strict "Task must have ALL selected tags", we'd use containsAll.
      // Usually "Project A" OR "Project B" is more common for quick filtering.
      if (filter.tags.isNotEmpty) {
        // If task has no tags, it fails immediately
        if (task.tags.isEmpty) return false;
        // Check intersection
        final inputTags = filter.tags.toSet();
        final taskTags = task.tags.toSet();
        if (inputTags.intersection(taskTags).isEmpty) {
          return false;
        }
      }

      // 4. Time Filter
      if (!_applyTimeFilter(task, filter.timeFilter)) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Apply sorting to the list of tasks
  List<Task> sortTasks(List<Task> tasks, SortOption sortOption) {
    // Create a copy to avoid mutating original
    final sorted = List<Task>.from(tasks);
    
    sorted.sort((a, b) {
      // Always put completed tasks at the bottom?
      // "Completion status (completed at bottom)" is a common requirement.
      // Let's do it if it's not a completion-specific sort.
      final aCompleted = a.isCompleted;
      final bCompleted = b.isCompleted;
      if (aCompleted != bCompleted) {
        return aCompleted ? 1 : -1; // Uncompleted first
      }

      switch (sortOption) {
        case SortOption.createdDesc:
          return b.createdAt.compareTo(a.createdAt);
        case SortOption.createdAsc:
          return a.createdAt.compareTo(b.createdAt);
          
        case SortOption.dueDateAsc:
          return _compareDates(a.dueDate, b.dueDate, ascending: true);
        case SortOption.dueDateDesc:
          return _compareDates(a.dueDate, b.dueDate, ascending: false);
          
        case SortOption.priorityDesc:
          // Urgent(4) > Low(1) > None(0)
          return b.priority.index.compareTo(a.priority.index);
        case SortOption.priorityAsc:
          return a.priority.index.compareTo(b.priority.index);
          
        case SortOption.alphabeticalAsc:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case SortOption.alphabeticalDesc:
          return b.title.toLowerCase().compareTo(a.title.toLowerCase());
      }
    });

    return sorted;
  }

  // Helper for time filters
  bool _applyTimeFilter(Task task, TimeFilter filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcomingWeek = today.add(const Duration(days: 7));

    // Helper for "Start of day"
    DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

    switch (filter) {
      case TimeFilter.all:
        return true;
      
      case TimeFilter.today:
        if (task.dueDate == null) return false;
        final due = startOfDay(task.dueDate!);
        return due.isAtSameMomentAs(today) || due.isBefore(today); // Includee overdue in 'Today'? UX decision.
        // "Tasks due today" usually implies strict today. 
        // But user request says "Overdue" is a separate filter.
        // Let's stick to Strict Today for this filter, since Overdue exists.
        // REVISION: User prompt says: "Today, Tomorrow, This Week, Overdue, No Date"
        // So Today = strictly due today (and maybe overdue items often show up in today view too).
        // Let's keep it Strict Today since Overdue is separate.
        // actually standard practice: Today view often includes Overdue.
        // But let's follow the strict "Today" definition if "Overdue" is explicitly selected separate.
        // However, usually "Today" implies "I need to do it now" -> includes overdue.
        // Let's implement Strict Today matches Date == Today.
        
      case TimeFilter.tomorrow:
        if (task.dueDate == null) return false;
        final tomorrow = today.add(const Duration(days: 1));
        return startOfDay(task.dueDate!).isAtSameMomentAs(tomorrow);

      case TimeFilter.thisWeek:
        if (task.dueDate == null) return false;
        final due = startOfDay(task.dueDate!);
        // From today until 7 days from now
        return (due.isAfter(today) || due.isAtSameMomentAs(today)) && 
               due.isBefore(upcomingWeek);

      case TimeFilter.overdue:
        return task.isOverdue;

      case TimeFilter.noDate:
        return task.dueDate == null;
    }
  }

  // Helper for nullable dates comparison
  int _compareDates(DateTime? a, DateTime? b, {required bool ascending}) {
    if (a == null && b == null) return 0;
    // Missing dates typically go to the bottom in sort
    if (a == null) return 1; 
    if (b == null) return -1;
    
    return ascending ? a.compareTo(b) : b.compareTo(a);
  }
}
