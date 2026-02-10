/// Task Repository
/// 
/// SQLite-based task persistence layer.
/// Replaces TaskDatabaseService with cross-isolate support.
library;

import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../../models/task.dart';
import '../../../models/recurring_pattern.dart';
import 'sqlite_database.dart';

/// Repository for task CRUD operations using SQLite
class TaskRepository {
  TaskRepository._();
  static final TaskRepository instance = TaskRepository._();

  /// Get database instance
  Future<Database> get _db async => SQLiteDatabase.instance.database;

  /// Add a new task
  Future<String> addTask(Task task) async {
    try {
      final db = await _db;
      await db.insert('tasks', _taskToMap(task));
      developer.log('Task added: ${task.id}', name: 'TaskRepository');
      return task.id;
    } catch (e, s) {
      developer.log('Failed to add task', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Update an existing task
  Future<void> updateTask(Task task) async {
    try {
      final db = await _db;
      await db.update(
        'tasks',
        _taskToMap(task),
        where: 'id = ?',
        whereArgs: [task.id],
      );
      developer.log('Task updated: ${task.id}', name: 'TaskRepository');
    } catch (e, s) {
      developer.log('Failed to update task', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Delete a task by ID
  Future<void> deleteTask(String id) async {
    try {
      final db = await _db;
      await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
      developer.log('Task deleted: $id', name: 'TaskRepository');
    } catch (e, s) {
      developer.log('Failed to delete task', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get a task by ID
  Future<Task?> getTask(String id) async {
    try {
      final db = await _db;
      final maps = await db.query('tasks', where: 'id = ?', whereArgs: [id]);
      if (maps.isEmpty) return null;
      return _mapToTask(maps.first);
    } catch (e, s) {
      developer.log('Failed to get task', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get all tasks
  Future<List<Task>> getAllTasks() async {
    try {
      final db = await _db;
      final maps = await db.query('tasks', orderBy: 'created_at DESC');
      developer.log('Retrieved ${maps.length} tasks', name: 'TaskRepository');
      return maps.map(_mapToTask).toList();
    } catch (e, s) {
      developer.log('Failed to get all tasks', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get tasks due today or overdue
  Future<List<Task>> getTodayTasks() async {
    try {
      final db = await _db;
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final tomorrowStart = todayStart.add(const Duration(days: 1));

      final maps = await db.query(
        'tasks',
        where: '(due_date < ? OR (due_date >= ? AND due_date < ?)) AND status != ?',
        whereArgs: [
          todayStart.millisecondsSinceEpoch,
          todayStart.millisecondsSinceEpoch,
          tomorrowStart.millisecondsSinceEpoch,
          TaskStatus.completed.index,
        ],
        orderBy: 'due_date ASC, priority DESC',
      );
      return maps.map(_mapToTask).toList();
    } catch (e, s) {
      developer.log('Failed to get today tasks', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get upcoming tasks (due after today)
  Future<List<Task>> getUpcomingTasks() async {
    try {
      final db = await _db;
      final now = DateTime.now();
      final tomorrowStart = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));

      final maps = await db.query(
        'tasks',
        where: 'due_date >= ? AND status != ?',
        whereArgs: [
          tomorrowStart.millisecondsSinceEpoch,
          TaskStatus.completed.index,
        ],
        orderBy: 'due_date ASC, priority DESC',
      );
      return maps.map(_mapToTask).toList();
    } catch (e, s) {
      developer.log('Failed to get upcoming tasks', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get completed tasks
  Future<List<Task>> getCompletedTasks() async {
    try {
      final db = await _db;
      final maps = await db.query(
        'tasks',
        where: 'status = ?',
        whereArgs: [TaskStatus.completed.index],
        orderBy: 'completed_at DESC',
      );
      return maps.map(_mapToTask).toList();
    } catch (e, s) {
      developer.log('Failed to get completed tasks', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get recurring tasks (active, not completed)
  Future<List<Task>> getRecurringTasks() async {
    try {
      final db = await _db;
      final maps = await db.query(
        'tasks',
        where: 'recurring_pattern IS NOT NULL AND status != ?',
        whereArgs: [TaskStatus.completed.index],
        orderBy: 'due_date ASC',
      );
      return maps.map(_mapToTask).toList();
    } catch (e, s) {
      developer.log('Failed to get recurring tasks', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get all tasks in a recurring series
  Future<List<Task>> getTasksBySeries(String seriesId) async {
    try {
      final db = await _db;
      final maps = await db.query(
        'tasks',
        where: 'series_id = ?',
        whereArgs: [seriesId],
        orderBy: 'created_at ASC',
      );
      return maps.map(_mapToTask).toList();
    } catch (e, s) {
      developer.log('Failed to get tasks by series', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Delete all tasks in a recurring series
  Future<int> deleteTaskSeries(String seriesId) async {
    try {
      final db = await _db;
      final count = await db.delete('tasks', where: 'series_id = ?', whereArgs: [seriesId]);
      developer.log('Deleted $count tasks in series: $seriesId', name: 'TaskRepository');
      return count;
    } catch (e, s) {
      developer.log('Failed to delete task series', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Clear all completed tasks
  Future<int> clearCompletedTasks() async {
    try {
      final db = await _db;
      final count = await db.delete(
        'tasks',
        where: 'status = ?',
        whereArgs: [TaskStatus.completed.index],
      );
      developer.log('Cleared $count completed tasks', name: 'TaskRepository');
      return count;
    } catch (e, s) {
      developer.log('Failed to clear completed tasks', name: 'TaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  // ========== Conversion Methods ==========

  /// Convert Task to SQLite map
  Map<String, dynamic> _taskToMap(Task task) {
    return {
      'id': task.id,
      'title': task.title,
      'description': task.description,
      'created_at': task.createdAt.millisecondsSinceEpoch,
      'due_date': task.dueDate?.millisecondsSinceEpoch,
      'due_time_hour': task.dueTime?.hour,
      'due_time_minute': task.dueTime?.minute,
      'priority': task.priority.index,
      'status': task.status.index,
      'tags': task.tags.isNotEmpty ? jsonEncode(task.tags) : null,
      'estimated_duration_minutes': task.estimatedDuration?.inMinutes,
      'recurring_pattern': task.recurringPattern != null 
          ? jsonEncode(task.recurringPattern!.toJson())
          : null,
      'parent_task_id': task.parentTaskId,
      'sort_order': task.sortOrder,
      'completed_at': task.completedAt?.millisecondsSinceEpoch,
      'source_text': task.sourceText,
      'project_id': task.projectId,
      'series_id': task.seriesId,
      'series_completion_count': task.seriesCompletionCount,
      'original_task_id': task.originalTaskId,
      'snoozed_until': task.snoozedUntil?.millisecondsSinceEpoch,
      'snooze_count': task.snoozeCount,
    };
  }

  /// Convert SQLite map to Task
  Task _mapToTask(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      dueDate: map['due_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['due_date'] as int)
          : null,
      dueTime: map['due_time_hour'] != null && map['due_time_minute'] != null
          ? TimeOfDay(hour: map['due_time_hour'] as int, minute: map['due_time_minute'] as int)
          : null,
      priority: TaskPriority.values[map['priority'] as int? ?? 0],
      status: TaskStatus.values[map['status'] as int? ?? 0],
      tags: map['tags'] != null
          ? List<String>.from(jsonDecode(map['tags'] as String))
          : const [],
      estimatedDuration: map['estimated_duration_minutes'] != null
          ? Duration(minutes: map['estimated_duration_minutes'] as int)
          : null,
      recurringPattern: map['recurring_pattern'] != null
          ? RecurringPattern.fromJson(jsonDecode(map['recurring_pattern'] as String))
          : null,
      parentTaskId: map['parent_task_id'] as String?,
      sortOrder: map['sort_order'] as int? ?? 0,
      completedAt: map['completed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['completed_at'] as int)
          : null,
      sourceText: map['source_text'] as String?,
      projectId: map['project_id'] as String?,
      seriesId: map['series_id'] as String?,
      seriesCompletionCount: map['series_completion_count'] as int? ?? 0,
      originalTaskId: map['original_task_id'] as String?,
      snoozedUntil: map['snoozed_until'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['snoozed_until'] as int)
          : null,
      snoozeCount: map['snooze_count'] as int? ?? 0,
    );
  }
}

