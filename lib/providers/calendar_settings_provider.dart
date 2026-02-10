import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/task.dart';
import '../../models/models.dart';
import 'task_list_provider.dart';

/// State notifier for calendar display settings
class CalendarSettingsNotifier extends StateNotifier<bool> {
  static const String _showCompletedKey = 'show_completed_in_calendar';
  
  CalendarSettingsNotifier() : super(true) {
    _loadSettings();
  }

  /// Load settings from Hive
  Future<void> _loadSettings() async {
    final box = await Hive.openBox('preferences');
    state = box.get(_showCompletedKey, defaultValue: true) as bool;
  }

  /// Toggle show completed setting
  Future<void> toggleShowCompleted(bool value) async {
    state = value;
    final box = await Hive.openBox('preferences');
    await box.put(_showCompletedKey, value);
  }
}

/// Provider for show completed tasks setting
final showCompletedTasksProvider = 
    StateNotifierProvider<CalendarSettingsNotifier, bool>(
  (ref) => CalendarSettingsNotifier(),
);

/// Provider for filtered calendar tasks based on settings
final filteredCalendarTasksProvider = Provider<List<Task>>((ref) {
  final taskList = ref.watch(taskListProvider);
  final allTasks = taskList.state.tasks;
  
  final showCompleted = ref.watch(showCompletedTasksProvider);
  if (showCompleted) return allTasks;
  
  return allTasks.where((t) => !t.isCompleted).toList();
});

/// Provider for calendar tasks grouped by date (Optimization)
/// Enables O(1) lookup instead of iterating the list for every cell
final calendarTasksMapProvider = Provider<Map<DateTime, List<Task>>>((ref) {
  final tasks = ref.watch(filteredCalendarTasksProvider);
  final Map<DateTime, List<Task>> map = {};
  
  for (final task in tasks) {
    if (task.dueDate == null) continue;
    
    // Normalize date to remove time
    final date = DateTime(
      task.dueDate!.year,
      task.dueDate!.month,
      task.dueDate!.day,
    );
    
    if (map.containsKey(date)) {
      map[date]!.add(task);
    } else {
      map[date] = [task];
    }
  }
  return map;
});
