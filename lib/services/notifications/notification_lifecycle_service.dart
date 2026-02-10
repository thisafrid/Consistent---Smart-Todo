/// Notification Lifecycle Service
/// 
/// Handles comprehensive notification lifecycle management:
/// - Syncing notifications with task changes
/// - Device reboot recovery
/// - Task completion/deletion handling
library;

import 'dart:developer' as developer;
import '../../models/task.dart';
import '../database/sqlite/task_repository.dart';
import '../database/sqlite/sqlite_database.dart';
import 'notification_service.dart';

/// Manages notification lifecycle in sync with task state
class NotificationLifecycleService {
  NotificationLifecycleService._();
  static final NotificationLifecycleService instance = NotificationLifecycleService._();

  /// Sync notifications when a task is updated
  Future<void> syncWithTask(Task oldTask, Task newTask) async {
    developer.log(
      'Syncing notifications for task ${newTask.id}',
      name: 'NotificationLifecycleService',
    );

    // Check what changed
    final dueDateChanged = oldTask.dueDate != newTask.dueDate;
    final completedChanged = oldTask.isCompleted != newTask.isCompleted;
    final deletedChanged = oldTask.id != newTask.id; // N/A in update

    if (completedChanged && newTask.isCompleted) {
      // Task was completed - cancel all notifications
      await handleTaskCompleted(newTask.id);
    } else if (dueDateChanged) {
      // Due date changed - reschedule notifications
      await handleTaskRescheduled(newTask);
    }
  }

  /// Handle task completion
  Future<void> handleTaskCompleted(String taskId) async {
    developer.log(
      'Task completed - cancelling notifications: $taskId',
      name: 'NotificationLifecycleService',
    );

    try {
      await NotificationService.instance.cancelTaskNotification(taskId);
    } catch (e) {
      developer.log(
        'Failed to cancel notification for completed task',
        name: 'NotificationLifecycleService',
        error: e,
      );
    }
  }

  /// Handle task deletion
  Future<void> handleTaskDeleted(String taskId) async {
    developer.log(
      'Task deleted - cancelling notifications: $taskId',
      name: 'NotificationLifecycleService',
    );

    try {
      await NotificationService.instance.cancelTaskNotification(taskId);
    } catch (e) {
      developer.log(
        'Failed to cancel notification for deleted task',
        name: 'NotificationLifecycleService',
        error: e,
      );
    }
  }

  /// Handle task reschedule (due date changed)
  Future<void> handleTaskRescheduled(Task task) async {
    developer.log(
      'Task rescheduled - updating notifications: ${task.id}',
      name: 'NotificationLifecycleService',
    );

    try {
      // Cancel old notifications
      await NotificationService.instance.cancelTaskNotification(task.id);

      // Schedule new notification if due date exists
      if (task.dueDate != null && !task.isCompleted) {
        await NotificationService.instance.scheduleTaskNotification(task);
      }
    } catch (e) {
      developer.log(
        'Failed to update notifications for rescheduled task',
        name: 'NotificationLifecycleService',
        error: e,
      );
    }
  }

  /// Handle device reboot - reschedule all pending notifications
  Future<void> handleDeviceReboot() async {
    developer.log(
      'Device rebooted - rescheduling all notifications',
      name: 'NotificationLifecycleService',
    );

    try {
      // Get all tasks with future due dates
      final tasks = await TaskRepository.instance.getAllTasks();
      final now = DateTime.now();

      int scheduled = 0;
      for (final task in tasks) {
        if (task.dueDate != null && 
            !task.isCompleted && 
            task.dueDate!.isAfter(now)) {
          await NotificationService.instance.scheduleTaskNotification(task);
          scheduled++;
        }
      }

      developer.log(
        'Rescheduled $scheduled notifications after reboot',
        name: 'NotificationLifecycleService',
      );
    } catch (e) {
      developer.log(
        'Failed to reschedule notifications after reboot',
        name: 'NotificationLifecycleService',
        error: e,
      );
    }
  }

  /// Check for and process pending reschedule actions
  /// Called when app becomes active
  Future<String?> checkPendingRescheduleAction() async {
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
        'Found pending reschedule action for task: $taskId',
        name: 'NotificationLifecycleService',
      );

      return taskId;
    } catch (e) {
      developer.log(
        'Error checking pending actions: $e',
        name: 'NotificationLifecycleService',
      );
      return null;
    }
  }

  /// Convert overdue regular notification to sticky
  Future<void> makeNotificationSticky(Task task) async {
    // Cancel old notifications
      await NotificationService.instance.cancelTaskNotification(task.id);

    // Show as sticky
    await NotificationService.instance.showStickyTaskNotification(task);
  }

  /// Get count of tasks that should have notifications but may have missed them
  Future<int> getMissedNotificationCount() async {
    try {
      final tasks = await TaskRepository.instance.getAllTasks();
      final now = DateTime.now();

      int missed = 0;
      for (final task in tasks) {
        if (task.dueDate != null && 
            !task.isCompleted && 
            task.dueDate!.isBefore(now)) {
          missed++;
        }
      }

      return missed;
    } catch (e) {
      return 0;
    }
  }
}
