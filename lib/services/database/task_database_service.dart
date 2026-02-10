/// Task Database Service
///
/// Provides persistent storage for tasks using Hive NoSQL database.
/// Implements singleton pattern to ensure single database instance.
library;

import 'dart:developer' as developer;
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/task.dart';
import 'database_error.dart';

/// Service for managing task persistence with Hive database
class TaskDatabaseService {
  static const String _boxName = 'tasks';
  static TaskDatabaseService? _instance;
  Box<Task>? _taskBox;
  bool _isInitialized = false;

  // Private constructor for singleton
  TaskDatabaseService._();

  /// Get singleton instance
  static TaskDatabaseService get instance {
    _instance ??= TaskDatabaseService._();
    return _instance!;
  }

  /// Initialize the database
  /// 
  /// Must be called before any database operations.
  /// Handles corruption by attempting recovery.
  Future<void> initialize() async {
    if (_isInitialized) {
      developer.log('Database already initialized', name: 'TaskDatabaseService');
      return;
    }

    try {
      developer.log('Initializing Hive database...', name: 'TaskDatabaseService');
      
      // Open the task box
      _taskBox = await Hive.openBox<Task>(_boxName);
      _isInitialized = true;
      
      developer.log(
        'Database initialized successfully with ${_taskBox!.length} tasks',
        name: 'TaskDatabaseService',
      );
    } catch (e, stackTrace) {
      developer.log(
        'Database initialization failed',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );

      // Attempt to recover from corruption
      if (e.toString().contains('corrupt') || 
          e.toString().contains('invalid') ||
          e.toString().contains('HiveError')) {
        developer.log(
          'Attempting to recover from corrupted database...',
          name: 'TaskDatabaseService',
        );
        
        try {
          // Delete the corrupted box
          await Hive.deleteBoxFromDisk(_boxName);
          
          // Try to open again
          _taskBox = await Hive.openBox<Task>(_boxName);
          _isInitialized = true;
          
          developer.log(
            'Database recovered successfully',
            name: 'TaskDatabaseService',
          );
        } catch (recoveryError, recoveryStackTrace) {
          throw DatabaseCorruptionException(
            'Failed to recover from database corruption',
            originalError: recoveryError,
            stackTrace: recoveryStackTrace,
          );
        }
      } else {
        throw DatabaseInitException(
          'Failed to initialize database',
          originalError: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  /// Ensure database is initialized
  void _ensureInitialized() {
    if (!_isInitialized || _taskBox == null) {
      throw DatabaseException(
        'Database not initialized. Call initialize() first.',
      );
    }
  }

  /// Add a new task to the database
  /// 
  /// Returns the task ID on success.
  /// Throws [DatabaseWriteException] on failure.
  Future<String> addTask(Task task) async {
    _ensureInitialized();
    
    try {
      await _taskBox!.put(task.id, task);
      developer.log(
        'Added task: ${task.id} - ${task.title}',
        name: 'TaskDatabaseService',
      );
      return task.id;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to add task',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseWriteException(
        'Failed to add task: ${task.id}',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Update an existing task
  /// 
  /// Throws [DatabaseWriteException] on failure.
  Future<void> updateTask(Task task) async {
    _ensureInitialized();
    
    try {
      await _taskBox!.put(task.id, task);
      developer.log(
        'Updated task: ${task.id} - ${task.title}',
        name: 'TaskDatabaseService',
      );
    } catch (e, stackTrace) {
      developer.log(
        'Failed to update task',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseWriteException(
        'Failed to update task: ${task.id}',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Delete a task by ID
  /// 
  /// Throws [DatabaseWriteException] on failure.
  Future<void> deleteTask(String id) async {
    _ensureInitialized();
    
    try {
      await _taskBox!.delete(id);
      developer.log(
        'Deleted task: $id',
        name: 'TaskDatabaseService',
      );
    } catch (e, stackTrace) {
      developer.log(
        'Failed to delete task',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseWriteException(
        'Failed to delete task: $id',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get all tasks from the database
  /// 
  /// Returns a list of all tasks, sorted by creation date.
  /// Throws [DatabaseReadException] on failure.
  List<Task> getAllTasks() {
    _ensureInitialized();
    
    try {
      final tasks = _taskBox!.values.toList();
      developer.log(
        'Retrieved ${tasks.length} tasks',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get all tasks',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve tasks',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get tasks due today or overdue
  List<Task> getTodayTasks() {
    _ensureInitialized();
    
    try {
      final now = DateTime.now();
      final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
      
      final tasks = _taskBox!.values.where((task) {
        if (task.isCompleted) return false;
        if (task.dueDate == null) return true; // No due date = show in today
        return task.dueDate!.isBefore(endOfToday) ||
            task.dueDate!.isAtSameMomentAs(endOfToday);
      }).toList();
      
      developer.log(
        'Retrieved ${tasks.length} tasks for today',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get today tasks',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve today tasks',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get upcoming tasks (due after today)
  List<Task> getUpcomingTasks() {
    _ensureInitialized();
    
    try {
      final now = DateTime.now();
      final startOfTomorrow = DateTime(now.year, now.month, now.day + 1);
      
      final tasks = _taskBox!.values.where((task) {
        if (task.isCompleted) return false;
        if (task.dueDate == null) return false;
        return task.dueDate!.isAfter(startOfTomorrow) ||
            task.dueDate!.isAtSameMomentAs(startOfTomorrow);
      }).toList();
      
      developer.log(
        'Retrieved ${tasks.length} upcoming tasks',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get upcoming tasks',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve upcoming tasks',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get completed tasks
  List<Task> getCompletedTasks() {
    _ensureInitialized();
    
    try {
      final tasks = _taskBox!.values.where((task) => task.isCompleted).toList();
      
      developer.log(
        'Retrieved ${tasks.length} completed tasks',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get completed tasks',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve completed tasks',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Clear all completed tasks from the database
  /// 
  /// Returns the number of tasks deleted.
  /// Throws [DatabaseWriteException] on failure.
  Future<int> clearCompletedTasks() async {
    _ensureInitialized();
    
    try {
      final completedIds = _taskBox!.values
          .where((task) => task.isCompleted)
          .map((task) => task.id)
          .toList();
      
      for (final id in completedIds) {
        await _taskBox!.delete(id);
      }
      
      developer.log(
        'Cleared ${completedIds.length} completed tasks',
        name: 'TaskDatabaseService',
      );
      return completedIds.length;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to clear completed tasks',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseWriteException(
        'Failed to clear completed tasks',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get a task by ID
  Task? getTask(String id) {
    _ensureInitialized();
    
    try {
      return _taskBox!.get(id);
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get task by ID',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve task: $id',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Close the database
  /// 
  /// Should be called when app is shutting down.
  Future<void> close() async {
    if (_taskBox?.isOpen ?? false) {
      await _taskBox!.close();
      _isInitialized = false;
      developer.log('Database closed', name: 'TaskDatabaseService');
    }
  }

  /// Get the number of tasks in the database
  int get taskCount => _taskBox?.length ?? 0;

  /// Check if database is initialized
  bool get isInitialized => _isInitialized;

  // ============ SERIES MANAGEMENT ============

  /// Get all tasks in a recurring series
  /// 
  /// Returns all tasks (completed and pending) that share the same seriesId.
  List<Task> getTasksBySeries(String seriesId) {
    _ensureInitialized();
    
    try {
      final tasks = _taskBox!.values
          .where((task) => task.seriesId == seriesId)
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      
      developer.log(
        'Retrieved ${tasks.length} tasks for series: $seriesId',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get tasks by series',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve series tasks: $seriesId',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get completed tasks in a series (for history view)
  List<Task> getSeriesHistory(String seriesId) {
    _ensureInitialized();
    
    try {
      final tasks = _taskBox!.values
          .where((task) => 
              task.seriesId == seriesId && 
              task.isCompleted)
          .toList()
        ..sort((a, b) => 
            (b.completedAt ?? b.createdAt).compareTo(a.completedAt ?? a.createdAt));
      
      developer.log(
        'Retrieved ${tasks.length} completed tasks for series: $seriesId',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get series history',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve series history: $seriesId',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Delete all tasks in a recurring series
  /// 
  /// Returns the number of tasks deleted.
  Future<int> deleteTaskSeries(String seriesId) async {
    _ensureInitialized();
    
    try {
      final seriesTaskIds = _taskBox!.values
          .where((task) => task.seriesId == seriesId)
          .map((task) => task.id)
          .toList();
      
      for (final id in seriesTaskIds) {
        await _taskBox!.delete(id);
      }
      
      developer.log(
        'Deleted ${seriesTaskIds.length} tasks in series: $seriesId',
        name: 'TaskDatabaseService',
      );
      return seriesTaskIds.length;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to delete task series',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseWriteException(
        'Failed to delete series: $seriesId',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get all recurring tasks (active, not completed)
  List<Task> getRecurringTasks() {
    _ensureInitialized();
    
    try {
      final tasks = _taskBox!.values
          .where((task) => task.isRecurring && !task.isCompleted)
          .toList();
      
      developer.log(
        'Retrieved ${tasks.length} recurring tasks',
        name: 'TaskDatabaseService',
      );
      return tasks;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to get recurring tasks',
        name: 'TaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );
      throw DatabaseReadException(
        'Failed to retrieve recurring tasks',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }
}
