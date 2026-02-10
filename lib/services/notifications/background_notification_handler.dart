/// Background Notification Action Handler
///
/// Handles notification actions (Complete, Snooze, Reschedule) when app is
/// terminated or backgrounded. Uses SQLite for cross-isolate database access.
library;

import 'dart:developer' as developer;
import 'dart:ui' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../database/sqlite/sqlite_database.dart';
import '../database/sqlite/task_repository.dart';
import 'notification_payload.dart';

/// Top-level background notification response handler
/// MUST be top-level or static for native code access
@pragma('vm:entry-point')
void onNotificationResponse(NotificationResponse response) {
  developer.log(
    'Background notification response: action=${response.actionId}',
    name: 'BackgroundNotificationHandler',
  );

  // Handle the action
  BackgroundNotificationHandler.instance.handleNotificationAction(response);
}

/// Background handler for notification actions
class BackgroundNotificationHandler {
  BackgroundNotificationHandler._();
  static final BackgroundNotificationHandler instance =
      BackgroundNotificationHandler._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// Handle notification action response
  @pragma('vm:entry-point')
  Future<void> handleNotificationAction(NotificationResponse response) async {
    developer.log(
      'Handling notification action: ${response.actionId}',
      name: 'BackgroundNotificationHandler',
    );

    // Parse payload
    if (response.payload == null) {
      developer.log(
        'No payload in notification response',
        name: 'BackgroundNotificationHandler',
      );
      return;
    }

    try {
      final payload = NotificationPayload.fromJson(response.payload!);

      // Route to appropriate handler based on action
      switch (response.actionId) {
        case 'complete_task':
          await _handleCompleteAction(payload.taskId);
          break;
        case 'snooze_task':
          await _handleQuickSnoozeAction(payload.taskId);
          break;
        case 'reschedule_task':
          // Reschedule requires opening the app to show the picker
          // Store the task ID for the app to pick up when it opens
          await _storeRescheduleIntent(payload.taskId);
          developer.log(
            'Reschedule intent stored for task: ${payload.taskId}',
            name: 'BackgroundNotificationHandler',
          );
          break;
        default:
          // Regular notification tap (no action button)
          developer.log('Notification tapped: ${payload.taskId}');
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error handling notification action',
        name: 'BackgroundNotificationHandler',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Handle Complete action - marks task as done using SQLite
  /// SQLite works natively across isolates - no more cache issues!
  @pragma('vm:entry-point')
  Future<void> _handleCompleteAction(String taskId) async {
    developer.log(
      'Processing Complete action for task: $taskId',
      name: 'BackgroundNotificationHandler',
    );

    try {
      // Initialize SQLite database (works across isolates!)
      await SQLiteDatabase.instance.database;
      developer.log(
        'SQLite database initialized in background',
        name: 'BackgroundNotificationHandler',
      );

      // Get task using repository
      final task = await TaskRepository.instance.getTask(taskId);

      if (task == null) {
        developer.log(
          'Task not found: $taskId - dismissing notification',
          name: 'BackgroundNotificationHandler',
        );
        await _dismissNotification(taskId);
        return;
      }

      developer.log(
        'Found task: ${task.title} (completed: ${task.isCompleted})',
        name: 'BackgroundNotificationHandler',
      );

      // Check if already completed
      if (task.isCompleted) {
        developer.log(
          'Task already completed: $taskId - dismissing notification',
          name: 'BackgroundNotificationHandler',
        );
        await _dismissNotification(taskId);
        return;
      }

      // Mark task as completed
      final completedTask = task.complete();

      // Update in database - SQLite auto-persists, no flush needed!
      await TaskRepository.instance.updateTask(completedTask);
      
      developer.log(
        '✅ Task marked complete in SQLite: $taskId',
        name: 'BackgroundNotificationHandler',
      );

      // Handle recurring tasks
      if (completedTask.isRecurring) {
        final nextTask = completedTask.createNextRecurrence();
        if (nextTask != null) {
          await TaskRepository.instance.addTask(nextTask);
          developer.log(
            '🔄 Created next recurrence: ${nextTask.id}',
            name: 'BackgroundNotificationHandler',
          );
        }
      }

      // Dismiss the notification
      await _dismissNotification(taskId);

      developer.log(
        '✅ Complete action processed successfully',
        name: 'BackgroundNotificationHandler',
      );
    } catch (e, stackTrace) {
      developer.log(
        '❌ Error completing task in background',
        name: 'BackgroundNotificationHandler',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Dismiss a notification by task ID
  Future<void> _dismissNotification(String taskId) async {
    try {
      // Convert task ID to notification ID (simple hash)
      final notificationId = taskId.hashCode.abs() % 2147483647;
      await _notificationsPlugin.cancel(notificationId);
      developer.log(
        'Notification dismissed: $taskId',
        name: 'BackgroundNotificationHandler',
      );
    } catch (e) {
      developer.log(
        'Failed to dismiss notification: $taskId',
        name: 'BackgroundNotificationHandler',
        error: e,
      );
    }
  }

  /// Store reschedule intent for app to pick up when opened
  Future<void> _storeRescheduleIntent(String taskId) async {
    try {
      // Store in SQLite as a pending action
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

      // Dismiss current notification
      await _dismissNotification(taskId);

      developer.log(
        'Reschedule intent stored: $taskId',
        name: 'BackgroundNotificationHandler',
      );
    } catch (e) {
      developer.log(
        'Failed to store reschedule intent',
        name: 'BackgroundNotificationHandler',
        error: e,
      );
    }
  }

  /// Handle Quick Snooze action - snoozes for 15 minutes by default
  @pragma('vm:entry-point')
  Future<void> _handleQuickSnoozeAction(String taskId) async {
    developer.log(
      'Processing Quick Snooze action for task: $taskId',
      name: 'BackgroundNotificationHandler',
    );

    try {
      // Initialize SQLite database
      await SQLiteDatabase.instance.database;

      // Get task
      final task = await TaskRepository.instance.getTask(taskId);

      if (task == null) {
        developer.log(
          'Task not found for snooze: $taskId',
          name: 'BackgroundNotificationHandler',
        );
        await _dismissNotification(taskId);
        return;
      }

      // Check snooze limit
      if (task.snoozeCount >= 3) {
        developer.log(
          'Max snoozes reached for task: $taskId',
          name: 'BackgroundNotificationHandler',
        );
        // Keep notification visible - user must complete or reschedule
        return;
      }

      // Calculate snooze time (15 minutes from now)
      final snoozeUntil = DateTime.now().add(const Duration(minutes: 15));
      final newSnoozeCount = task.snoozeCount + 1;

      // Update task with snooze info
      final snoozedTask = task.copyWith(
        snoozedUntil: snoozeUntil,
        snoozeCount: newSnoozeCount,
      );

      await TaskRepository.instance.updateTask(snoozedTask);

      developer.log(
        '⏰ Task snoozed until $snoozeUntil (snooze #$newSnoozeCount)',
        name: 'BackgroundNotificationHandler',
      );

      // Log to snooze history
      try {
        final db = await SQLiteDatabase.instance.database;
        await db.insert('snooze_history', {
          'task_id': taskId,
          'snoozed_at': DateTime.now().millisecondsSinceEpoch,
          'snoozed_until': snoozeUntil.millisecondsSinceEpoch,
          'duration_minutes': 15,
          'snooze_number': newSnoozeCount,
        });
      } catch (e) {
        // Non-critical
        developer.log('Failed to log snooze history: $e', name: 'BackgroundNotificationHandler');
      }

      // Dismiss current notification
      await _dismissNotification(taskId);

      // Schedule new notification at snooze time
      await _scheduleSnoozeNotification(snoozedTask, snoozeUntil, newSnoozeCount);

      developer.log(
        '✅ Quick snooze processed successfully',
        name: 'BackgroundNotificationHandler',
      );
    } catch (e, stackTrace) {
      developer.log(
        '❌ Error snoozing task in background',
        name: 'BackgroundNotificationHandler',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Schedule notification for snoozed time
  Future<void> _scheduleSnoozeNotification(
    dynamic task,
    DateTime snoozeUntil,
    int snoozeCount,
  ) async {
    try {
      // Build title with ordinal snooze count
      String titlePrefix;
      if (snoozeCount == 0) {
        titlePrefix = '⏰';
      } else if (snoozeCount == 1) {
        titlePrefix = '⏰ 1st Reminder:';
      } else if (snoozeCount == 2) {
        titlePrefix = '⏰ 2nd Reminder:';
      } else if (snoozeCount >= 3) {
        titlePrefix = '🚨 Final Reminder:';
      } else {
        titlePrefix = '⏰';
      }

      final notificationTitle = '$titlePrefix ${task.title}';

      // Schedule using zonedSchedule
      await _notificationsPlugin.zonedSchedule(
        (task.id as String).hashCode.abs() % 2147483647,
        notificationTitle,
        'Tap to open task',
        await _convertToTZDateTime(snoozeUntil),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'high_priority_sticky',
            'Important Task Reminders',
            channelDescription: 'High priority task notifications',
            importance: Importance.high,
            priority: Priority.high,
            ongoing: true,
            autoCancel: false,
            color: snoozeCount >= 3 
                ? const Color(0xFFD32F2F)  // Red for final reminder
                : const Color(0xFFFFA726), // Orange
            colorized: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      developer.log(
        'Snooze notification scheduled for $snoozeUntil',
        name: 'BackgroundNotificationHandler',
      );
    } catch (e) {
      developer.log(
        'Failed to schedule snooze notification: $e',
        name: 'BackgroundNotificationHandler',
      );
    }
  }

  /// Convert DateTime to TZDateTime with timezone initialization
  Future<tz.TZDateTime> _convertToTZDateTime(DateTime dateTime) async {
    // Initialize timezone if not already done (required in background isolate)
    try {
      tz.local; // Check if initialized
    } catch (e) {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    return tz.TZDateTime.from(dateTime, tz.local);
  }
}
