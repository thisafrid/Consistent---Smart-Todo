import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'task.dart';

part 'task_filter.g.dart';

/// Filter criteria for task list
@HiveType(typeId: 6)
class TaskFilter {
  @HiveField(0)
  final TaskStatus? status; // null = all

  @HiveField(1)
  final TimeFilter timeFilter;

  @HiveField(2)
  final List<TaskPriority> priorities; // Empty = all

  @HiveField(3)
  final List<String> tags; // Empty = all

  @HiveField(4)
  final SortOption sortOption;

  const TaskFilter({
    this.status,
    this.timeFilter = TimeFilter.all,
    this.priorities = const [],
    this.tags = const [],
    this.sortOption = SortOption.createdDesc,
  });

  /// Create a default filter (All tasks, sorted by creation date)
  factory TaskFilter.defaultValue() => const TaskFilter();

  /// Whether any filter is applied (excluding sort)
  bool get hasFilters =>
      status != null ||
      timeFilter != TimeFilter.all ||
      priorities.isNotEmpty ||
      tags.isNotEmpty;

  /// Count of active filters
  int get activeFilterCount {
    int count = 0;
    if (status != null) count++;
    if (timeFilter != TimeFilter.all) count++;
    if (priorities.isNotEmpty) count++;
    if (tags.isNotEmpty) count++;
    return count;
  }

  TaskFilter copyWith({
    TaskStatus? status,
    bool clearStatus = false,
    TimeFilter? timeFilter,
    List<TaskPriority>? priorities,
    List<String>? tags,
    SortOption? sortOption,
  }) {
    return TaskFilter(
      status: clearStatus ? null : (status ?? this.status),
      timeFilter: timeFilter ?? this.timeFilter,
      priorities: priorities ?? this.priorities,
      tags: tags ?? this.tags,
      sortOption: sortOption ?? this.sortOption,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskFilter &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          timeFilter == other.timeFilter &&
          _listEquals(priorities, other.priorities) &&
          _listEquals(tags, other.tags) &&
          sortOption == other.sortOption;

  @override
  int get hashCode =>
      status.hashCode ^
      timeFilter.hashCode ^
      Object.hashAll(priorities) ^
      Object.hashAll(tags) ^
      sortOption.hashCode;

  bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    // Check if every element in a is in b and vice-versa (treating as set equality for logic, even if storage is list)
    // Or just simple list equality if order matters? 
    // For filters, order usually doesn't matter, but let's stick to simple list equality or set equality logic.
    // Given we just changed from Set, let's just use Set logic for equality to be safe against order changes that shouldn't trigger updates.
    return a.toSet().containsAll(b) && b.toSet().containsAll(a);
  }
}

/// Time-based filter options
@HiveType(typeId: 7)
enum TimeFilter {
  @HiveField(0)
  all,
  @HiveField(1)
  today,
  @HiveField(2)
  tomorrow,
  @HiveField(3)
  thisWeek,
  @HiveField(4)
  overdue,
  @HiveField(5)
  noDate,
}

/// Available sorting options
@HiveType(typeId: 8)
enum SortOption {
  @HiveField(0)
  createdDesc, // Newest first
  @HiveField(1)
  createdAsc, // Oldest first
  @HiveField(2)
  dueDateAsc, // Earliest due first
  @HiveField(3)
  dueDateDesc, // Latest due first
  @HiveField(4)
  priorityDesc, // High to Low
  @HiveField(5)
  priorityAsc, // Low to High
  @HiveField(6)
  alphabeticalAsc, // A-Z
  @HiveField(7)
  alphabeticalDesc, // Z-A
}

extension TimeFilterExtension on TimeFilter {
  String get label {
    switch (this) {
      case TimeFilter.all:
        return 'All Time';
      case TimeFilter.today:
        return 'Today';
      case TimeFilter.tomorrow:
        return 'Tomorrow';
      case TimeFilter.thisWeek:
        return 'This Week';
      case TimeFilter.overdue:
        return 'Overdue';
      case TimeFilter.noDate:
        return 'No Date';
    }
  }
}

extension SortOptionExtension on SortOption {
  String get label {
    switch (this) {
      case SortOption.createdDesc:
        return 'Newest First';
      case SortOption.createdAsc:
        return 'Oldest First';
      case SortOption.dueDateAsc:
        return 'Due Date (Earliest)';
      case SortOption.dueDateDesc:
        return 'Due Date (Latest)';
      case SortOption.priorityDesc:
        return 'Priority (High-Low)';
      case SortOption.priorityAsc:
        return 'Priority (Low-High)';
      case SortOption.alphabeticalAsc:
        return 'Name (A-Z)';
      case SortOption.alphabeticalDesc:
        return 'Name (Z-A)';
    }
  }
}
