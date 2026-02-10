/// Notification Navigation Service
/// 
/// Handles navigation from notification actions to specific screens.
/// Uses pending actions stored in SQLite to navigate when app opens.
library;

import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../database/sqlite/sqlite_database.dart';
import '../database/sqlite/task_repository.dart';

/// Callback type for opening reschedule sheet
typedef OpenRescheduleCallback = void Function(Task task);

/// Service to handle navigation from notifications
class NotificationNavigationService {
  NotificationNavigationService._();
  static final NotificationNavigationService instance = NotificationNavigationService._();

  /// Global navigator key for navigation from anywhere
  static GlobalKey<NavigatorState>? _navigatorKey;

  /// Set the navigator key (called from main.dart)
  static void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  /// Pending task to open (checked by HomeScreen)
  String? _pendingRescheduleTaskId;
  
  /// Get pending reschedule task ID and clear it
  String? consumePendingRescheduleTaskId() {
    final taskId = _pendingRescheduleTaskId;
    _pendingRescheduleTaskId = null;
    return taskId;
  }

  /// Check for and consume pending reschedule actions from database
  /// Returns the task ID if there's a pending action, null otherwise
  Future<String?> checkAndConsumePendingRescheduleAction() async {
    try {
      final db = await SQLiteDatabase.instance.database;
      
      // Check if table exists
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='pending_actions'"
      );
      
      if (tables.isEmpty) return null;

      // Get oldest pending reschedule action
      final results = await db.query(
        'pending_actions',
        where: 'action_type = ?',
        whereArgs: ['reschedule'],
        orderBy: 'created_at ASC',
        limit: 1,
      );

      if (results.isEmpty) return null;

      final taskId = results.first['task_id'] as String;
      final actionId = results.first['id'] as int;

      // Delete the processed action
      await db.delete(
        'pending_actions',
        where: 'id = ?',
        whereArgs: [actionId],
      );

      developer.log(
        'Found and consumed pending reschedule action for task: $taskId',
        name: 'NotificationNavigationService',
      );

      _pendingRescheduleTaskId = taskId;
      return taskId;
    } catch (e) {
      developer.log(
        'Error checking pending actions: $e',
        name: 'NotificationNavigationService',
      );
      return null;
    }
  }

  /// Get task by ID
  Future<Task?> getTaskById(String taskId) async {
    try {
      return await TaskRepository.instance.getTask(taskId);
    } catch (e) {
      developer.log(
        'Failed to get task: $e',
        name: 'NotificationNavigationService',
      );
      return null;
    }
  }

  /// Store a reschedule intent (called when notification action is triggered)
  Future<void> storeRescheduleIntent(String taskId) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      
      // Create pending_actions table if not exists
      await db.execute('''
        CREATE TABLE IF NOT EXISTS pending_actions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          action_type TEXT NOT NULL,
          task_id TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');

      // Insert pending reschedule action
      await db.insert('pending_actions', {
        'action_type': 'reschedule',
        'task_id': taskId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

      developer.log(
        'Reschedule intent stored: $taskId',
        name: 'NotificationNavigationService',
      );
    } catch (e) {
      developer.log(
        'Failed to store reschedule intent: $e',
        name: 'NotificationNavigationService',
      );
    }
  }
}
