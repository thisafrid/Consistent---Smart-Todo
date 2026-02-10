/// Task List State Management
///
/// Manages the list of tasks with add, remove, toggle, and filtering capabilities.
/// Integrates with SQLite database for persistent storage and notification scheduling.
/// Now includes recurring task completion with next occurrence generation.
library;

import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../models/task.dart';
import '../services/database/sqlite/task_repository.dart';
import '../services/notifications/notification_service.dart';
import '../services/recurrence/recurrence_engine.dart';
import '../services/settings_service.dart';
import 'notification_provider.dart';
import 'filter_provider.dart'; // Exports TaskFilter, TaskFilterService, providers
import 'project_provider.dart';
import 'recurrence_provider.dart';

/// State for the task list
@immutable
class TaskListState {
  final List<Task> tasks;
  final bool isLoading;
  final String? error;

  const TaskListState({
    this.tasks = const [],
    this.isLoading = false,
    this.error,
  });

  /// Get today's tasks (due today or overdue)
  List<Task> get todayTasks {
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return tasks.where((task) {
      if (task.isCompleted) return false;
      if (task.dueDate == null) return true; // No due date = show in today
      return task.dueDate!.isBefore(endOfToday) ||
          task.dueDate!.isAtSameMomentAs(endOfToday);
    }).toList()
      ..sort(_compareTasks);
  }

  /// Get upcoming tasks (due after today)
  List<Task> get upcomingTasks {
    final now = DateTime.now();
    final startOfTomorrow = DateTime(now.year, now.month, now.day + 1);

    return tasks.where((task) {
      if (task.isCompleted) return false;
      if (task.dueDate == null) return false;
      return task.dueDate!.isAfter(startOfTomorrow) ||
          task.dueDate!.isAtSameMomentAs(startOfTomorrow);
    }).toList()
      ..sort(_compareTasks);
  }

  /// Get completed tasks
  List<Task> get completedTasks {
    return tasks.where((task) => task.isCompleted).toList()
      ..sort((a, b) => (b.completedAt ?? DateTime.now())
          .compareTo(a.completedAt ?? DateTime.now()));
  }

  /// Get recurring tasks
  List<Task> get recurringTasks {
    return tasks.where((task) => task.isRecurring && !task.isCompleted).toList();
  }

  /// Whether there are any incomplete tasks
  bool get hasIncompleteTasks => tasks.any((t) => !t.isCompleted);

  /// Whether task list is empty
  bool get isEmpty => tasks.isEmpty;

  /// Compare tasks for sorting (priority first, then due date)
  static int _compareTasks(Task a, Task b) {
    // Priority first (higher priority = lower index)
    final priorityCompare = a.priority.index.compareTo(b.priority.index);
    if (priorityCompare != 0) return priorityCompare;

    // Then due date (earlier = first)
    if (a.dueDate != null && b.dueDate != null) {
      return a.dueDate!.compareTo(b.dueDate!);
    }
    if (a.dueDate != null) return -1;
    if (b.dueDate != null) return 1;

    // Finally by creation date
    return a.createdAt.compareTo(b.createdAt);
  }

  TaskListState copyWith({
    List<Task>? tasks,
    bool? isLoading,
    String? error,
  }) {
    return TaskListState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Notifier for task list state management with database persistence
class TaskListNotifier extends ChangeNotifier {
  final TaskRepository _taskRepository;
  final NotificationService _notificationService;
  final RecurrenceEngine _recurrenceEngine;
  TaskListState _state = const TaskListState(isLoading: true);

  TaskListNotifier(
    this._taskRepository, 
    this._notificationService,
    this._recurrenceEngine,
  ) {
    _loadTasksFromDatabase();
  }

  TaskListState get state => _state;

  /// Load tasks from database on initialization
  Future<void> _loadTasksFromDatabase() async {
    try {
      developer.log('Loading tasks from database...', name: 'TaskListNotifier');
      
      // SQLite returns Future, so we await
      final tasks = await _taskRepository.getAllTasks();
      
      _state = _state.copyWith(
        tasks: tasks,
        isLoading: false,
        error: null,
      );
      notifyListeners();
      
      developer.log('Loaded ${tasks.length} tasks', name: 'TaskListNotifier');
    } catch (e, stackTrace) {
      developer.log(
        'Failed to load tasks from database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      _state = _state.copyWith(
        isLoading: false,
        error: 'Failed to load tasks: ${e.toString()}',
      );
      notifyListeners();
    }
  }

  void _updateState(TaskListState newState) {
    _state = newState;
    notifyListeners();
  }

  /// Add a new task and save to database
  Future<void> addTask(Task task) async {
    // Update UI immediately for responsiveness
    _updateState(_state.copyWith(
      tasks: [..._state.tasks, task],
    ));

    // Persist to database
    try {
      await _taskRepository.addTask(task);
      developer.log('Task saved to database: ${task.id}', name: 'TaskListNotifier');
      
      // Schedule notification if task has due date
      if (task.dueDate != null && !task.isCompleted) {
        try {
          final settings = SettingsService().settings;
          await _notificationService.scheduleTaskNotification(
            task,
            vibrationEnabled: settings.vibration,
            soundEnabled: true,
          );
        } catch (e) {
          developer.log(
            'Failed to schedule notification (non-critical)',
            name: 'TaskListNotifier',
            error: e,
          );
        }
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to save task to database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      // Rollback UI state on database error
      _updateState(_state.copyWith(
        tasks: _state.tasks.where((t) => t.id != task.id).toList(),
        error: 'Failed to save task: ${e.toString()}',
      ));
    }
  }

  /// Add multiple tasks and save to database
  Future<void> addTasks(List<Task> tasks) async {
    // Update UI immediately
    _updateState(_state.copyWith(
      tasks: [..._state.tasks, ...tasks],
    ));

    // Persist to database
    try {
      for (final task in tasks) {
        await _taskRepository.addTask(task);
      }
      developer.log('${tasks.length} tasks saved to database', name: 'TaskListNotifier');
    } catch (e, stackTrace) {
      developer.log(
        'Failed to save tasks to database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      // Rollback UI state
      final taskIds = tasks.map((t) => t.id).toSet();
      _updateState(_state.copyWith(
        tasks: _state.tasks.where((t) => !taskIds.contains(t.id)).toList(),
        error: 'Failed to save tasks: ${e.toString()}',
      ));
    }
  }

  /// Remove a task by ID and delete from database
  Future<void> removeTask(String id) async {
    // Store the task in case we need to rollback
    final removedTask = _state.tasks.firstWhere((t) => t.id == id);
    
    // Update UI immediately
    _updateState(_state.copyWith(
      tasks: _state.tasks.where((t) => t.id != id).toList(),
    ));

    // Delete from database
    try {
      await _taskRepository.deleteTask(id);
      developer.log('Task deleted from database: $id', name: 'TaskListNotifier');
      
      // Cancel notification
      try {
        await _notificationService.cancelTaskNotification(id);
      } catch (e) {
        developer.log(
          'Failed to cancel notification (non-critical)',
          name: 'TaskListNotifier',
          error: e,
        );
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to delete task from database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      // Rollback UI state
      _updateState(_state.copyWith(
        tasks: [..._state.tasks, removedTask],
        error: 'Failed to delete task: ${e.toString()}',
      ));
    }
  }

  /// Toggle task completion and update in database
  /// 
  /// For recurring tasks, this completes the current occurrence and
  /// generates the next occurrence automatically.
  /// Toggle task completion and update in database
  /// 
  /// For recurring tasks, this completes the current occurrence and
  /// generates the next occurrence automatically.
  /// Returns the next task occurrence if one was generated (for recurring tasks).
  Future<Task?> toggleComplete(String id) async {
    // Store original task for rollback
    final originalTask = _state.tasks.firstWhere((t) => t.id == id);
    
    // Handle recurring tasks differently
    if (originalTask.isRecurring && !originalTask.isCompleted) {
      return await _completeRecurringTask(originalTask);
    }

    // Non-recurring task: simple toggle
    await _toggleNonRecurringComplete(id, originalTask);
    return null;
  }

  /// Complete a recurring task and generate next occurrence
  Future<Task?> _completeRecurringTask(Task task) async {
    developer.log(
      'Completing recurring task: ${task.id} - ${task.title}',
      name: 'TaskListNotifier',
    );

    final result = _recurrenceEngine.completeRecurringTask(task);
    
    // Update UI immediately
    var updatedTasks = _state.tasks.map((t) {
      if (t.id == task.id) return result.completedTask;
      return t;
    }).toList();

    // Add next occurrence if series continues
    if (result.nextTask != null) {
      updatedTasks = [...updatedTasks, result.nextTask!];
    }

    _updateState(_state.copyWith(tasks: updatedTasks));

    // Persist to database
    try {
      // Update completed task
      await _taskRepository.updateTask(result.completedTask);
      developer.log(
        'Recurring task completed: ${task.id}',
        name: 'TaskListNotifier',
      );

      // Add next occurrence
      if (result.nextTask != null) {
        await _taskRepository.addTask(result.nextTask!);
        developer.log(
          'Next occurrence created: ${result.nextTask!.id} due ${result.nextTask!.dueDate}',
          name: 'TaskListNotifier',
        );

        // Schedule notification for next occurrence
        if (result.nextTask!.dueDate != null) {
          try {
            final settings = SettingsService().settings;
            await _notificationService.scheduleTaskNotification(
              result.nextTask!,
              vibrationEnabled: settings.vibration,
              soundEnabled: true,
            );
          } catch (e) {
            developer.log(
              'Failed to schedule next notification (non-critical)',
              name: 'TaskListNotifier',
              error: e,
            );
          }
        }
      }

      // Cancel notification for completed task
      try {
        await _notificationService.cancelTaskNotification(task.id);
      } catch (e) {
        developer.log(
          'Failed to cancel notification (non-critical)',
          name: 'TaskListNotifier',
          error: e,
        );
      }

      if (result.seriesEnded) {
        developer.log(
          'Recurring series ended for: ${task.title}',
          name: 'TaskListNotifier',
        );
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to complete recurring task',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );

      // Rollback UI state
      _updateState(_state.copyWith(
        tasks: _state.tasks.map((t) => t.id == task.id ? task : t).toList()
          ..removeWhere((t) => t.id == result.nextTask?.id),
        error: 'Failed to complete recurring task: ${e.toString()}',
      ));
      return null;
    }
    
    return result.nextTask;
  }

  /// Skip a recurring task to its next occurrence without completing
  Future<void> skipToNextOccurrence(String id) async {
    final task = _state.tasks.firstWhere((t) => t.id == id);
    
    if (!task.isRecurring) {
      developer.log('Task is not recurring, cannot skip', name: 'TaskListNotifier');
      return;
    }

    final result = _recurrenceEngine.completeRecurringTask(task, skipOnly: true);
    
    // Update UI immediately
    _updateState(_state.copyWith(
      tasks: _state.tasks.map((t) {
        if (t.id == id) return result.completedTask;
        return t;
      }).toList(),
    ));

    // Persist to database
    try {
      await _taskRepository.updateTask(result.completedTask);
      developer.log(
        'Skipped to next occurrence: ${result.completedTask.dueDate}',
        name: 'TaskListNotifier',
      );

      // Reschedule notification for new date
      if (result.completedTask.dueDate != null) {
        try {
          await _notificationService.cancelTaskNotification(id);
          final settings = SettingsService().settings;
          await _notificationService.scheduleTaskNotification(
            result.completedTask,
            vibrationEnabled: settings.vibration,
            soundEnabled: true,
          );
        } catch (e) {
          developer.log(
            'Failed to reschedule notification (non-critical)',
            name: 'TaskListNotifier',
            error: e,
          );
        }
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to skip recurring task',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );

      // Rollback UI state
      _updateState(_state.copyWith(
        tasks: _state.tasks.map((t) => t.id == id ? task : t).toList(),
        error: 'Failed to skip task: ${e.toString()}',
      ));
    }
  }

  /// Toggle non-recurring task completion
  Future<void> _toggleNonRecurringComplete(String id, Task originalTask) async {
    // 1. Calculate the updated state for the toggled task
    var updatedTasks = [
      for (final task in _state.tasks)
        if (task.id == id)
          task.copyWith(
            status: task.isCompleted ? TaskStatus.pending : TaskStatus.completed,
            completedAt: task.isCompleted ? null : DateTime.now(),
          )
        else
          task,
    ];

    // 2. Check for cleanup of future recurring task
    // If we are UN-completing a task part of a series, we should remove the 
    // "next" occurrence that was automatically generated to prevent duplicates.
    String? taskToDeleteId;

    if (originalTask.isCompleted && originalTask.isPartOfSeries) {
      final nextCompletionCount = originalTask.seriesCompletionCount + 1;
      try {
        // Find the "future" task: Same series, next count, and currently pending
        final futureTask = _state.tasks.firstWhere((t) => 
            t.seriesId == originalTask.seriesId &&
            t.seriesCompletionCount == nextCompletionCount &&
            !t.isCompleted
        );
        
        taskToDeleteId = futureTask.id;
        
        // Remove it from the local list immediately
        updatedTasks = updatedTasks.where((t) => t.id != taskToDeleteId).toList();
        
        developer.log(
          'Found future recurring task to cleanup: $taskToDeleteId', 
          name: 'TaskListNotifier'
        );
      } catch (_) {
        // No future task found, which is normal if user deleted it manually
      }
    }
    
    _updateState(_state.copyWith(tasks: updatedTasks));

    // 3. Update in database
    try {
      final updatedTask = updatedTasks.firstWhere((t) => t.id == id);
      await _taskRepository.updateTask(updatedTask);
      developer.log('Task status updated in database: $id', name: 'TaskListNotifier');
      
      // Handle cleanup deletion in DB
      if (taskToDeleteId != null) {
        await _taskRepository.deleteTask(taskToDeleteId);
        try {
          await _notificationService.cancelTaskNotification(taskToDeleteId);
        } catch (e) {
          // Ignore notification error
        }
        developer.log('Cleaned up future recurring task from database', name: 'TaskListNotifier');
      }

      // Handle notification for the toggled task
      try {
        if (updatedTask.isCompleted) {
          // Cancel notification when task is completed
          await _notificationService.cancelTaskNotification(id);
        } else if (updatedTask.dueDate != null) {
          // Reschedule notification if task is uncompleted and has due date
          final settings = SettingsService().settings;
          await _notificationService.scheduleTaskNotification(
            updatedTask,
            vibrationEnabled: settings.vibration,
            soundEnabled: true,
          );
        }
      } catch (e) {
        developer.log(
          'Failed to update notification (non-critical)',
          name: 'TaskListNotifier',
          error: e,
        );
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to update task status in database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      // Rollback UI state (Reload from original state)
      // Note: We'd ideally rollback the delete too, but for now we just revert visual state.
      // If delete failed, it's fine. If update failed, we revert.
      // Simplest rollback is to revert 'id' task to 'originalTask' and re-add 'taskToDeleteId' if it was removed?
      // For simplicity, we just reload the whole list from DB or simple revert of the specific task
      _updateState(_state.copyWith(
        tasks: [
           for (final task in _state.tasks)
            if (task.id == id) originalTask else task
        ],
        error: 'Failed to update task: ${e.toString()}',
      ));
    }
  }

  /// Update a task and save to database
  Future<void> updateTask(Task updatedTask) async {
    // Store original task for rollback
    final originalTask = _state.tasks.firstWhere((t) => t.id == updatedTask.id);
    
    // Update UI immediately
    _updateState(_state.copyWith(
      tasks: [
        for (final task in _state.tasks)
          if (task.id == updatedTask.id) updatedTask else task,
      ],
    ));

    // Update in database
    try {
      await _taskRepository.updateTask(updatedTask);
      developer.log('Task updated in database: ${updatedTask.id}', name: 'TaskListNotifier');
    } catch (e, stackTrace) {
      developer.log(
        'Failed to update task in database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      // Rollback UI state
      _updateState(_state.copyWith(
        tasks: [
          for (final task in _state.tasks)
            if (task.id == updatedTask.id) originalTask else task,
        ],
        error: 'Failed to update task: ${e.toString()}',
      ));
    }
  }

  /// Clear all completed tasks from database
  Future<void> clearCompleted() async {
    // Store completed tasks for rollback
    final completedTasks = _state.tasks.where((t) => t.isCompleted).toList();
    
    // Update UI immediately
    _updateState(_state.copyWith(
      tasks: _state.tasks.where((t) => !t.isCompleted).toList(),
    ));

    // Delete from database
    try {
      await _taskRepository.clearCompletedTasks();
      developer.log('Cleared completed tasks from database', name: 'TaskListNotifier');
    } catch (e, stackTrace) {
      developer.log(
        'Failed to clear completed tasks from database',
        name: 'TaskListNotifier',
        error: e,
        stackTrace: stackTrace,
      );
      
      // Rollback UI state
      _updateState(_state.copyWith(
        tasks: [..._state.tasks, ...completedTasks],
        error: 'Failed to clear completed tasks: ${e.toString()}',
      ));
    }
  }

  /// Clear all tasks
  void clearAll() {
    _updateState(_state.copyWith(tasks: []));
  }
}

/// Riverpod provider for task list notifier
final taskListProvider = ChangeNotifierProvider<TaskListNotifier>((ref) {
  final taskRepository = TaskRepository.instance;
  final notificationService = ref.watch(notificationServiceProvider);
  final recurrenceEngine = ref.watch(recurrenceEngineProvider);
  return TaskListNotifier(taskRepository, notificationService, recurrenceEngine);
});

/// Provider for filtered and sorted tasks
final filteredTaskListProvider = Provider<List<Task>>((ref) {
  final taskListState = ref.watch(taskListProvider);
  final filter = ref.watch(taskFilterProvider);
  final filterService = ref.watch(taskFilterServiceProvider);
  final selectedProjectId = ref.watch(selectedProjectProvider);

  // 1. Get all tasks
  List<Task> tasks = taskListState.state.tasks;

  // 1.5 Filter by Project (High-level context)
  if (selectedProjectId != null) {
    tasks = tasks.where((t) => t.projectId == selectedProjectId).toList();
  }

  // 2. Apply Filters
  tasks = filterService.filterTasks(tasks, filter);

  // 3. Apply Sorting
  tasks = filterService.sortTasks(tasks, filter.sortOption);

  return tasks;
});

// ============ OPTIMIZED SELECTOR PROVIDERS ============
// These providers use select() to only rebuild when specific data changes

/// Provider for total task count (optimized - only rebuilds on count change)
final taskCountProvider = Provider<int>((ref) {
  return ref.watch(
    taskListProvider.select((notifier) => notifier.state.tasks.length)
  );
});

/// Provider for incomplete task count (for badges/counters)
final incompleteTaskCountProvider = Provider<int>((ref) {
  return ref.watch(
    taskListProvider.select((notifier) => 
      notifier.state.tasks.where((t) => !t.isCompleted).length
    )
  );
});

/// Provider for today's task count
final todayTaskCountProvider = Provider<int>((ref) {
  return ref.watch(
    taskListProvider.select((notifier) => notifier.state.todayTasks.length)
  );
});

/// Provider for completed task count
final completedTaskCountProvider = Provider<int>((ref) {
  return ref.watch(
    taskListProvider.select((notifier) => notifier.state.completedTasks.length)
  );
});

/// Provider for checking if loading
final isLoadingProvider = Provider<bool>((ref) {
  return ref.watch(
    taskListProvider.select((notifier) => notifier.state.isLoading)
  );
});

/// Provider for checking if there are any tasks
final hasTasksProvider = Provider<bool>((ref) {
  return ref.watch(
    taskListProvider.select((notifier) => notifier.state.tasks.isNotEmpty)
  );
});

/// Provider for active filter count (optimized rebuilds)
final activeFilterCountProvider = Provider<int>((ref) {
  return ref.watch(
    taskFilterProvider.select((filter) => filter.activeFilterCount)
  );
});
