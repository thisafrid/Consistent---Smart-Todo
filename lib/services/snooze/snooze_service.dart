/// Snooze Service
/// 
/// Handles smart snooze logic including time calculations,
/// snooze limits, and analytics tracking.
library;

import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';
import '../../models/task.dart';
import '../database/sqlite/sqlite_database.dart';
import '../database/sqlite/task_repository.dart';
import '../notifications/notification_service.dart';
import '../settings_service.dart';

/// Snooze duration options
enum SnoozeDuration {
  fifteenMinutes,
  thirtyMinutes,
  oneHour,
  twoHours,
  thisEvening,
  tomorrowMorning,
}

/// Extension for snooze duration labels and values
extension SnoozeDurationExtension on SnoozeDuration {
  String get label {
    switch (this) {
      case SnoozeDuration.fifteenMinutes:
        return '15 minutes';
      case SnoozeDuration.thirtyMinutes:
        return '30 minutes';
      case SnoozeDuration.oneHour:
        return '1 hour';
      case SnoozeDuration.twoHours:
        return '2 hours';
      case SnoozeDuration.thisEvening:
        return 'This evening';
      case SnoozeDuration.tomorrowMorning:
        return 'Tomorrow morning';
    }
  }

  String get icon {
    switch (this) {
      case SnoozeDuration.fifteenMinutes:
        return '⏱️';
      case SnoozeDuration.thirtyMinutes:
        return '⏰';
      case SnoozeDuration.oneHour:
        return '🕐';
      case SnoozeDuration.twoHours:
        return '🕑';
      case SnoozeDuration.thisEvening:
        return '🌆';
      case SnoozeDuration.tomorrowMorning:
        return '🌅';
    }
  }

  int get minutes {
    switch (this) {
      case SnoozeDuration.fifteenMinutes:
        return 15;
      case SnoozeDuration.thirtyMinutes:
        return 30;
      case SnoozeDuration.oneHour:
        return 60;
      case SnoozeDuration.twoHours:
        return 120;
      case SnoozeDuration.thisEvening:
        return -1; // Calculated dynamically
      case SnoozeDuration.tomorrowMorning:
        return -2; // Calculated dynamically
    }
  }
}

/// Smart Snooze Service
class SnoozeService {
  SnoozeService._();
  static final SnoozeService instance = SnoozeService._();

  /// Calculate snooze end time for a given duration
  DateTime calculateSnoozeTime(SnoozeDuration duration) {
    final now = DateTime.now();

    switch (duration) {
      case SnoozeDuration.fifteenMinutes:
        return now.add(const Duration(minutes: 15));
      case SnoozeDuration.thirtyMinutes:
        return now.add(const Duration(minutes: 30));
      case SnoozeDuration.oneHour:
        return now.add(const Duration(hours: 1));
      case SnoozeDuration.twoHours:
        return now.add(const Duration(hours: 2));
      case SnoozeDuration.thisEvening:
        return _calculateThisEvening(now);
      case SnoozeDuration.tomorrowMorning:
        return _calculateTomorrowMorning(now);
    }
  }

  /// Calculate "This Evening" time
  DateTime _calculateThisEvening(DateTime now) {
    final settings = SettingsService().settings;
    final eveningHour = settings.eveningHour; // From Hive settings
    
    final todayEvening = DateTime(now.year, now.month, now.day, eveningHour);
    
    // If it's already past evening, schedule for tomorrow evening
    if (now.isAfter(todayEvening)) {
      return todayEvening.add(const Duration(days: 1));
    }
    return todayEvening;
  }

  /// Calculate "Tomorrow Morning" time
  DateTime _calculateTomorrowMorning(DateTime now) {
    final settings = SettingsService().settings;
    final morningHour = settings.morningHour; // From Hive settings
    
    final tomorrow = now.add(const Duration(days: 1));
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, morningHour);
  }

  /// Get available snooze options based on snooze count with smart reordering
  Future<List<SnoozeDuration>> getAvailableOptions(int snoozeCount) async {
    List<SnoozeDuration> baseOptions;
    
    // Progressive reduction of options
    if (snoozeCount >= 3) {
      // After 3 snoozes, only short durations available
      baseOptions = [
        SnoozeDuration.fifteenMinutes,
        SnoozeDuration.thirtyMinutes,
      ];
    } else if (snoozeCount >= 2) {
      // After 2 snoozes, no 2-hour option
      baseOptions = [
        SnoozeDuration.fifteenMinutes,
        SnoozeDuration.thirtyMinutes,
        SnoozeDuration.oneHour,
        SnoozeDuration.thisEvening,
        SnoozeDuration.tomorrowMorning,
      ];
    } else {
      // All options available
      baseOptions = SnoozeDuration.values.toList();
    }

    // Smart reordering based on user analytics
    try {
      final mostUsed = await getMostUsedDuration();
      if (mostUsed != null && baseOptions.contains(mostUsed)) {
        // Move most-used duration to front
        baseOptions.remove(mostUsed);
        baseOptions.insert(0, mostUsed);
      }
    } catch (e) {
      // If analytics fails, just use default order
      developer.log('Failed to get analytics for smart reordering: $e', name: 'SnoozeService');
    }

    return baseOptions;
  }

  /// Snooze a task and reschedule notification
  Future<Task> snoozeTask(
    Task task,
    SnoozeDuration duration,
  ) async {
    final snoozeUntil = calculateSnoozeTime(duration);
    final newSnoozeCount = task.snoozeCount + 1;

    developer.log(
      'Snoozing task ${task.id} until $snoozeUntil (snooze #$newSnoozeCount)',
      name: 'SnoozeService',
    );

    // Update task with snooze info
    final snoozedTask = task.copyWith(
      snoozedUntil: snoozeUntil,
      snoozeCount: newSnoozeCount,
    );

    // Save to database
    await TaskRepository.instance.updateTask(snoozedTask);

    // Log to snooze history for analytics
    await _logSnoozeHistory(
      taskId: task.id,
      snoozedAt: DateTime.now(),
      snoozedUntil: snoozeUntil,
      durationMinutes: duration.minutes > 0 
          ? duration.minutes 
          : snoozeUntil.difference(DateTime.now()).inMinutes,
      snoozeNumber: newSnoozeCount,
    );

    // Cancel current notification and schedule new one
    await _rescheduleNotification(snoozedTask, snoozeUntil);

    developer.log(
      '✅ Task snoozed successfully until $snoozeUntil',
      name: 'SnoozeService',
    );

    return snoozedTask;
  }

  /// Quick snooze with default duration (15 minutes)
  Future<Task> quickSnooze(Task task) async {
    return snoozeTask(task, SnoozeDuration.fifteenMinutes);
  }

  /// Cancel snooze and show notification now
  Future<Task> cancelSnooze(Task task) async {
    developer.log('Cancelling snooze for task ${task.id}', name: 'SnoozeService');

    final unsnoozedTask = task.copyWith(
      snoozedUntil: null,
    );

    await TaskRepository.instance.updateTask(unsnoozedTask);

    // Show notification immediately
    await NotificationService.instance.scheduleTaskNotification(unsnoozedTask);

    return unsnoozedTask;
  }

  /// Reschedule notification for snoozed time
  Future<void> _rescheduleNotification(Task task, DateTime snoozeUntil) async {
    try {
      // Cancel existing notification
      await NotificationService.instance.cancelTaskNotification(task.id);

      // Schedule new notification at snooze time
      // The notification service will handle the scheduling
      await NotificationService.instance.scheduleTaskNotification(
        task.copyWith(
          dueDate: snoozeUntil,
          dueTime: null, // Use snoozeUntil as exact time
        ),
      );

      developer.log(
        'Rescheduled notification for ${task.id} at $snoozeUntil',
        name: 'SnoozeService',
      );
    } catch (e, s) {
      developer.log(
        'Failed to reschedule notification',
        name: 'SnoozeService',
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Log snooze to history for analytics
  Future<void> _logSnoozeHistory({
    required String taskId,
    required DateTime snoozedAt,
    required DateTime snoozedUntil,
    required int durationMinutes,
    required int snoozeNumber,
  }) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      await db.insert('snooze_history', {
        'task_id': taskId,
        'snoozed_at': snoozedAt.millisecondsSinceEpoch,
        'snoozed_until': snoozedUntil.millisecondsSinceEpoch,
        'duration_minutes': durationMinutes,
        'snooze_number': snoozeNumber,
      });
      developer.log('Logged snooze to history', name: 'SnoozeService');
    } catch (e) {
      // Non-critical, just log
      developer.log('Failed to log snooze history: $e', name: 'SnoozeService');
    }
  }

  /// Get snooze analytics for a task
  Future<List<Map<String, dynamic>>> getSnoozeHistory(String taskId) async {
    final db = await SQLiteDatabase.instance.database;
    return db.query(
      'snooze_history',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'snoozed_at DESC',
    );
  }

  /// Get most used snooze duration (for smart defaults)
  Future<SnoozeDuration?> getMostUsedDuration() async {
    try {
      final db = await SQLiteDatabase.instance.database;
      final result = await db.rawQuery('''
        SELECT duration_minutes, COUNT(*) as count 
        FROM snooze_history 
        GROUP BY duration_minutes 
        ORDER BY count DESC 
        LIMIT 1
      ''');

      if (result.isEmpty) return null;

      final minutes = result.first['duration_minutes'] as int;
      return _minutesToDuration(minutes);
    } catch (e) {
      return null;
    }
  }

  SnoozeDuration? _minutesToDuration(int minutes) {
    if (minutes == 15) return SnoozeDuration.fifteenMinutes;
    if (minutes == 30) return SnoozeDuration.thirtyMinutes;
    if (minutes == 60) return SnoozeDuration.oneHour;
    if (minutes == 120) return SnoozeDuration.twoHours;
    return null;
  }

  /// Format snooze time for display
  static String formatSnoozeTime(DateTime snoozeUntil) {
    final now = DateTime.now();
    final diff = snoozeUntil.difference(now);

    if (diff.inMinutes < 60) {
      return 'in ${diff.inMinutes} min';
    } else if (diff.inHours < 24) {
      final hour = snoozeUntil.hour;
      final minute = snoozeUntil.minute;
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return 'at $displayHour:${minute.toString().padLeft(2, '0')} $period';
    } else {
      return 'tomorrow at ${snoozeUntil.hour}:${snoozeUntil.minute.toString().padLeft(2, '0')}';
    }
  }
}
