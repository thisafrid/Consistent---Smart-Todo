import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/task_filter.dart';
export '../models/task_filter.dart'; // Re-export for consumers
import '../models/task.dart'; // Needed for Enums
import '../services/filtering/task_filter_service.dart';
export '../services/filtering/task_filter_service.dart'; // Re-export for consumers

/// Provider for the TaskFilterService
final taskFilterServiceProvider = Provider<TaskFilterService>((ref) {
  return TaskFilterService();
});

/// Provider for the current filter state
final taskFilterProvider = StateNotifierProvider<TaskFilterNotifier, TaskFilter>((ref) {
  return TaskFilterNotifier();
});

/// Notifier to manage filter state and persistence
class TaskFilterNotifier extends StateNotifier<TaskFilter> {
  static const String _boxName = 'filter_preferences';
  static const String _key = 'current_filter';
  Box<TaskFilter>? _box;

  TaskFilterNotifier() : super(TaskFilter.defaultValue()) {
    _init();
  }

  Future<void> _init() async {
    // Open box if not already open
    if (!Hive.isBoxOpen(_boxName)) {
      _box = await Hive.openBox<TaskFilter>(_boxName);
    } else {
      _box = Hive.box<TaskFilter>(_boxName);
    }

    // Load saved filter
    final savedFilter = _box?.get(_key);
    if (savedFilter != null) {
      state = savedFilter;
    }
  }

  /// Set the entire filter
  void setFilter(TaskFilter filter) {
    state = filter;
    _saveFilter();
  }

  /// Update individual filter components
  void updateFilter({
    TaskStatus? status,
    bool clearStatus = false,
    TimeFilter? timeFilter,
    List<TaskPriority>? priorities,
    List<String>? tags,
    SortOption? sortOption,
  }) {
    state = state.copyWith(
      status: status,
      clearStatus: clearStatus,
      timeFilter: timeFilter,
      priorities: priorities,
      tags: tags,
      sortOption: sortOption,
    );
    _saveFilter();
  }

  /// clear all filters (reset to default, keeping sort option usually, or fully reset?)
  /// User request: "Clear All Filters" button.
  /// Usually "Clear All" resets filters but might keep Sort? 
  /// Let's fully reset to default value.
  void clearAllFilters() {
    state = TaskFilter.defaultValue();
    _saveFilter();
  }
  
  /// Toggle a priority in the filter
  void togglePriority(TaskPriority priority) {
    final current = List<TaskPriority>.from(state.priorities);
    if (current.contains(priority)) {
      current.remove(priority);
    } else {
      current.add(priority);
    }
    updateFilter(priorities: current);
  }

  /// Toggle a tag in the filter
  void toggleTag(String tag) {
    final current = List<String>.from(state.tags);
    if (current.contains(tag)) {
      current.remove(tag);
    } else {
      current.add(tag);
    }
    updateFilter(tags: current);
  }

  Future<void> _saveFilter() async {
    await _box?.put(_key, state);
  }
}

