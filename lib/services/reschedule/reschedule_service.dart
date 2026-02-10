/// Reschedule Service
/// 
/// Handles smart reschedule logic including time calculations,
/// smart suggestions based on patterns, and analytics tracking.
library;

import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../database/sqlite/sqlite_database.dart';
import '../database/sqlite/task_repository.dart';
import '../notifications/notification_service.dart';
import '../notifications/notification_service.dart';
import '../settings_service.dart';

/// Reschedule option types
enum RescheduleOption {
  laterToday,
  thisEvening,
  tomorrowMorning,
  tomorrowAfternoon,
  thisWeekend,
  nextWeek,
  inTwoWeeks,
  noDate,
  custom,
}

/// Time suggestion for adaptive rescheduling
class TimeSuggestion {
  final TimeOfDay time;
  final String reason;
  final double confidence;

  const TimeSuggestion({
    required this.time,
    required this.reason,
    this.confidence = 0.5,
  });
}

/// Extension for reschedule option labels and icons
extension RescheduleOptionExtension on RescheduleOption {
  String get label {
    switch (this) {
      case RescheduleOption.laterToday:
        return 'Later Today';
      case RescheduleOption.thisEvening:
        return 'This Evening';
      case RescheduleOption.tomorrowMorning:
        return 'Tomorrow Morning';
      case RescheduleOption.tomorrowAfternoon:
        return 'Tomorrow Afternoon';
      case RescheduleOption.thisWeekend:
        return 'This Weekend';
      case RescheduleOption.nextWeek:
        return 'Next Week';
      case RescheduleOption.inTwoWeeks:
        return 'In 2 Weeks';
      case RescheduleOption.noDate:
        return 'No Due Date';
      case RescheduleOption.custom:
        return 'Pick Date & Time';
    }
  }

  String get icon {
    switch (this) {
      case RescheduleOption.laterToday:
        return '🕐';
      case RescheduleOption.thisEvening:
        return '🌆';
      case RescheduleOption.tomorrowMorning:
        return '🌅';
      case RescheduleOption.tomorrowAfternoon:
        return '☀️';
      case RescheduleOption.thisWeekend:
        return '📅';
      case RescheduleOption.nextWeek:
        return '📆';
      case RescheduleOption.inTwoWeeks:
        return '🗓️';
      case RescheduleOption.noDate:
        return '❌';
      case RescheduleOption.custom:
        return '📋';
    }
  }
}

/// Smart Reschedule Service
class RescheduleService {
  RescheduleService._();
  static final RescheduleService instance = RescheduleService._();

  /// Calculate reschedule time for a given option
  DateTime? calculateRescheduleTime(RescheduleOption option) {
    final now = DateTime.now();
    final settings = SettingsService().settings;
    final morningHour = settings.morningHour;
    final eveningHour = settings.eveningHour;

    switch (option) {
      case RescheduleOption.laterToday:
        // 3 hours from now, but not past midnight
        final later = now.add(const Duration(hours: 3));
        if (later.day != now.day) {
          // If it would be past midnight, set to 11:59 PM today
          return DateTime(now.year, now.month, now.day, 23, 59);
        }
        return later;

      case RescheduleOption.thisEvening:
        final todayEvening = DateTime(now.year, now.month, now.day, eveningHour);
        if (now.isAfter(todayEvening)) {
          // Already past evening, schedule for tomorrow evening
          return todayEvening.add(const Duration(days: 1));
        }
        return todayEvening;

      case RescheduleOption.tomorrowMorning:
        final tomorrow = now.add(const Duration(days: 1));
        return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, morningHour);

      case RescheduleOption.tomorrowAfternoon:
        final tomorrow = now.add(const Duration(days: 1));
        return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14); // 2 PM

      case RescheduleOption.thisWeekend:
        return _nextWeekend(now);

      case RescheduleOption.nextWeek:
        return _nextMonday(now, morningHour);

      case RescheduleOption.inTwoWeeks:
        final twoWeeks = now.add(const Duration(days: 14));
        return DateTime(twoWeeks.year, twoWeeks.month, twoWeeks.day, morningHour);

      case RescheduleOption.noDate:
        return null; // Will remove due date

      case RescheduleOption.custom:
        return null; // Handled by custom picker
    }
  }

  /// Calculate next weekend (Saturday 10 AM)
  DateTime _nextWeekend(DateTime now) {
    int daysUntilSaturday = DateTime.saturday - now.weekday;
    if (daysUntilSaturday <= 0) {
      daysUntilSaturday += 7; // Next week's Saturday
    }
    final saturday = now.add(Duration(days: daysUntilSaturday));
    return DateTime(saturday.year, saturday.month, saturday.day, 10); // 10 AM
  }

  /// Calculate next Monday
  DateTime _nextMonday(DateTime now, int morningHour) {
    int daysUntilMonday = DateTime.monday - now.weekday;
    if (daysUntilMonday <= 0) {
      daysUntilMonday += 7; // Next week's Monday
    }
    final monday = now.add(Duration(days: daysUntilMonday));
    return DateTime(monday.year, monday.month, monday.day, morningHour);
  }

  /// Get available reschedule options
  List<RescheduleOption> getAvailableOptions() {
    final now = DateTime.now();
    final options = <RescheduleOption>[];

    // Later Today only if there's enough time left in the day
    if (now.hour < 21) {
      options.add(RescheduleOption.laterToday);
    }

    // This Evening only if before evening
    final settings = SettingsService().settings;
    if (now.hour < settings.eveningHour) {
      options.add(RescheduleOption.thisEvening);
    }

    // Always show these
    options.addAll([
      RescheduleOption.tomorrowMorning,
      RescheduleOption.tomorrowAfternoon,
      RescheduleOption.thisWeekend,
      RescheduleOption.nextWeek,
      RescheduleOption.inTwoWeeks,
      RescheduleOption.noDate,
    ]);

    return options;
  }

  /// Reschedule a task to a new date/time
  Future<Task> rescheduleTask(
    Task task,
    DateTime? newDueDate, {
    String? optionUsed,
  }) async {
    developer.log(
      'Rescheduling task ${task.id} to $newDueDate',
      name: 'RescheduleService',
    );

    final oldDueDate = task.dueDate;

    // Update task with new due date and reset snooze
    final rescheduledTask = task.copyWith(
      dueDate: newDueDate,
      dueTime: newDueDate != null 
          ? TimeOfDay(hour: newDueDate.hour, minute: newDueDate.minute)
          : null,
      snoozedUntil: null, // Reset snooze
      snoozeCount: 0,     // Reset snooze count
    );

    // Save to database
    await TaskRepository.instance.updateTask(rescheduledTask);

    // Log to reschedule history
    await _logRescheduleHistory(
      taskId: task.id,
      oldDueDate: oldDueDate,
      newDueDate: newDueDate,
      optionUsed: optionUsed,
    );

    // Handle notifications
    await _updateNotifications(rescheduledTask, newDueDate);

    developer.log(
      '✅ Task rescheduled successfully to $newDueDate',
      name: 'RescheduleService',
    );

    return rescheduledTask;
  }

  /// Remove due date from task
  Future<Task> removeTaskDueDate(Task task) async {
    developer.log('Removing due date from task ${task.id}', name: 'RescheduleService');

    final updatedTask = task.copyWith(
      dueDate: null,
      dueTime: null,
      snoozedUntil: null,
      snoozeCount: 0,
    );

    await TaskRepository.instance.updateTask(updatedTask);

    // Cancel all notifications
    await NotificationService.instance.cancelTaskNotification(task.id);

    await _logRescheduleHistory(
      taskId: task.id,
      oldDueDate: task.dueDate,
      newDueDate: null,
      optionUsed: 'no_date',
    );

    return updatedTask;
  }

  /// Update notifications after reschedule
  Future<void> _updateNotifications(Task task, DateTime? newDueDate) async {
    try {
      // Cancel existing notifications
      await NotificationService.instance.cancelTaskNotification(task.id);

      // Schedule new notification if there's a due date
      if (newDueDate != null && !task.isCompleted) {
        await NotificationService.instance.scheduleTaskNotification(task);
      }

      developer.log(
        'Updated notifications for task ${task.id}',
        name: 'RescheduleService',
      );
    } catch (e, s) {
      developer.log(
        'Failed to update notifications',
        name: 'RescheduleService',
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Log reschedule to history for analytics
  Future<void> _logRescheduleHistory({
    required String taskId,
    required DateTime? oldDueDate,
    required DateTime? newDueDate,
    String? optionUsed,
  }) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      await db.insert('reschedule_history', {
        'task_id': taskId,
        'old_due_date': oldDueDate?.millisecondsSinceEpoch,
        'new_due_date': newDueDate?.millisecondsSinceEpoch,
        'rescheduled_at': DateTime.now().millisecondsSinceEpoch,
        'option_used': optionUsed,
      });
      developer.log('Logged reschedule to history', name: 'RescheduleService');
    } catch (e) {
      developer.log('Failed to log reschedule history: $e', name: 'RescheduleService');
    }
  }

  /// Get reschedule analytics for a task
  Future<List<Map<String, dynamic>>> getRescheduleHistory(String taskId) async {
    final db = await SQLiteDatabase.instance.database;
    return db.query(
      'reschedule_history',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'rescheduled_at DESC',
    );
  }

  /// Get most used reschedule option
  Future<String?> getMostUsedOption() async {
    try {
      final db = await SQLiteDatabase.instance.database;
      final result = await db.rawQuery('''
        SELECT option_used, COUNT(*) as count 
        FROM reschedule_history 
        WHERE option_used IS NOT NULL
        GROUP BY option_used 
        ORDER BY count DESC 
        LIMIT 1
      ''');

      if (result.isEmpty) return null;
      return result.first['option_used'] as String?;
    } catch (e) {
      return null;
    }
  }

  /// Get smart suggestion based on patterns
  Future<String?> getSmartSuggestion(Task task) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      
      // Check if this task has been rescheduled multiple times
      final rescheduleCount = await db.rawQuery('''
        SELECT COUNT(*) as count FROM reschedule_history WHERE task_id = ?
      ''', [task.id]);
      
      final count = rescheduleCount.first['count'] as int? ?? 0;
      
      if (count >= 3) {
        return 'This task has been rescheduled $count times. Consider breaking it down or deleting it.';
      }

      // Check day of week patterns
      final now = DateTime.now();
      if (now.weekday == DateTime.friday) {
        return 'It\'s Friday! Consider scheduling for Monday morning.';
      }

      // Check time of day patterns
      if (now.hour >= 18) {
        return 'Evening tasks are often better completed in the morning.';
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Get adaptive reschedule suggestions (list of specific times)
  Future<List<TimeSuggestion>> getAdaptiveSuggestions(Task task) async {
    // Return empty list - contextual timing feature removed
    return <TimeSuggestion>[];
  }

  /// Format reschedule time for display
  static String formatRescheduleTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = dateTime.difference(now);
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    // Format time
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final timeStr = '$displayHour:${minute.toString().padLeft(2, '0')} $period';

    // Check if today
    if (dateTime.day == now.day && dateTime.month == now.month && dateTime.year == now.year) {
      return 'Today at $timeStr';
    }

    // Check if tomorrow
    final tomorrow = now.add(const Duration(days: 1));
    if (dateTime.day == tomorrow.day && dateTime.month == tomorrow.month && dateTime.year == tomorrow.year) {
      return 'Tomorrow at $timeStr';
    }

    // Check if within a week
    if (diff.inDays < 7 && diff.inDays > 0) {
      return '${weekdays[dateTime.weekday - 1]} at $timeStr';
    }

    // Full date
    return '${weekdays[dateTime.weekday - 1]}, ${months[dateTime.month - 1]} ${dateTime.day} at $timeStr';
  }
}
