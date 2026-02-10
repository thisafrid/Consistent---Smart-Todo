/// Notification Analytics Service
/// 
/// Tracks notification events and provides insights for the analytics dashboard.
library;

import 'dart:developer' as developer;
import '../database/sqlite/sqlite_database.dart';

/// Stats model for notification analytics
class NotificationStats {
  final int totalNotifications;
  final int stickyNotifications;
  final int completedFromNotification;
  final int snoozedCount;
  final int rescheduledCount;
  final int dismissedCount;
  final double responseRate;
  final Duration averageResponseTime;
  final Map<int, int> notificationsByHour; // hour -> count

  const NotificationStats({
    required this.totalNotifications,
    required this.stickyNotifications,
    required this.completedFromNotification,
    required this.snoozedCount,
    required this.rescheduledCount,
    required this.dismissedCount,
    required this.responseRate,
    required this.averageResponseTime,
    required this.notificationsByHour,
  });

  /// Create empty stats
  factory NotificationStats.empty() => const NotificationStats(
    totalNotifications: 0,
    stickyNotifications: 0,
    completedFromNotification: 0,
    snoozedCount: 0,
    rescheduledCount: 0,
    dismissedCount: 0,
    responseRate: 0.0,
    averageResponseTime: Duration.zero,
    notificationsByHour: {},
  );
}

/// Service for tracking and analyzing notification events
class NotificationAnalyticsService {
  NotificationAnalyticsService._();
  static final NotificationAnalyticsService instance = NotificationAnalyticsService._();

  /// Record when a notification is shown
  Future<int> recordNotificationShown({
    required String taskId,
    required String notificationType,
  }) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      
      final id = await db.insert('notification_history', {
        'task_id': taskId,
        'notification_type': notificationType,
        'shown_at': DateTime.now().millisecondsSinceEpoch,
      });

      developer.log(
        'Recorded notification shown: task=$taskId, type=$notificationType, id=$id',
        name: 'NotificationAnalytics',
      );

      return id;
    } catch (e) {
      developer.log('Failed to record notification: $e', name: 'NotificationAnalytics');
      return -1;
    }
  }

  /// Record when user takes action on a notification
  Future<void> recordNotificationAction({
    required int notificationId,
    required String action, // 'complete', 'snooze', 'reschedule', 'dismiss'
  }) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      final now = DateTime.now().millisecondsSinceEpoch;

      // Get the original shown_at time
      final results = await db.query(
        'notification_history',
        columns: ['shown_at'],
        where: 'id = ?',
        whereArgs: [notificationId],
      );

      int? responseTimeMs;
      if (results.isNotEmpty) {
        final shownAt = results.first['shown_at'] as int?;
        if (shownAt != null) {
          responseTimeMs = now - shownAt;
        }
      }

      await db.update(
        'notification_history',
        {
          'action_taken': action,
          'action_at': now,
          'response_time_ms': responseTimeMs,
        },
        where: 'id = ?',
        whereArgs: [notificationId],
      );

      developer.log(
        'Recorded action: id=$notificationId, action=$action, responseTime=${responseTimeMs}ms',
        name: 'NotificationAnalytics',
      );
    } catch (e) {
      developer.log('Failed to record action: $e', name: 'NotificationAnalytics');
    }
  }

  /// Get statistics for the last N days
  Future<NotificationStats> getStats({int days = 30}) async {
    try {
      final db = await SQLiteDatabase.instance.database;
      final cutoff = DateTime.now()
          .subtract(Duration(days: days))
          .millisecondsSinceEpoch;

      // Total notifications
      final totalResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM notification_history 
        WHERE shown_at >= ?
      ''', [cutoff]);
      final total = (totalResult.first['count'] as int?) ?? 0;

      // Sticky notifications
      final stickyResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM notification_history 
        WHERE shown_at >= ? AND notification_type = 'sticky'
      ''', [cutoff]);
      final sticky = (stickyResult.first['count'] as int?) ?? 0;

      // Action breakdown
      final actionsResult = await db.rawQuery('''
        SELECT action_taken, COUNT(*) as count FROM notification_history 
        WHERE shown_at >= ?
        GROUP BY action_taken
      ''', [cutoff]);

      int completed = 0, snoozed = 0, rescheduled = 0, dismissed = 0;
      for (final row in actionsResult) {
        final action = row['action_taken'] as String?;
        final count = (row['count'] as int?) ?? 0;
        switch (action) {
          case 'complete':
            completed = count;
            break;
          case 'snooze':
            snoozed = count;
            break;
          case 'reschedule':
            rescheduled = count;
            break;
          case 'dismiss':
          case null:
            dismissed = count;
            break;
        }
      }

      // Response rate
      final withActionResult = await db.rawQuery('''
        SELECT COUNT(*) as count FROM notification_history 
        WHERE shown_at >= ? AND action_taken IS NOT NULL
      ''', [cutoff]);
      final withAction = (withActionResult.first['count'] as int?) ?? 0;
      final responseRate = total > 0 ? (withAction / total) * 100 : 0.0;

      // Average response time
      final avgTimeResult = await db.rawQuery('''
        SELECT AVG(response_time_ms) as avg_time FROM notification_history 
        WHERE shown_at >= ? AND response_time_ms IS NOT NULL
      ''', [cutoff]);
      final avgTimeMs = (avgTimeResult.first['avg_time'] as num?)?.toInt() ?? 0;

      // Notifications by hour
      final byHourResult = await db.rawQuery('''
        SELECT 
          CAST((shown_at / 1000 / 3600) % 24 AS INTEGER) as hour,
          COUNT(*) as count 
        FROM notification_history 
        WHERE shown_at >= ?
        GROUP BY hour
        ORDER BY hour
      ''', [cutoff]);

      final byHour = <int, int>{};
      for (final row in byHourResult) {
        final hour = (row['hour'] as int?) ?? 0;
        final count = (row['count'] as int?) ?? 0;
        byHour[hour] = count;
      }

      return NotificationStats(
        totalNotifications: total,
        stickyNotifications: sticky,
        completedFromNotification: completed,
        snoozedCount: snoozed,
        rescheduledCount: rescheduled,
        dismissedCount: dismissed,
        responseRate: responseRate,
        averageResponseTime: Duration(milliseconds: avgTimeMs),
        notificationsByHour: byHour,
      );
    } catch (e) {
      developer.log('Failed to get stats: $e', name: 'NotificationAnalytics');
      return NotificationStats.empty();
    }
  }

  /// Get smart insights based on patterns
  Future<List<String>> getInsights() async {
    final insights = <String>[];
    
    try {
      final db = await SQLiteDatabase.instance.database;
      final thirtyDaysAgo = DateTime.now()
          .subtract(const Duration(days: 30))
          .millisecondsSinceEpoch;

      // Morning vs evening completion rates
      final morningResult = await db.rawQuery('''
        SELECT 
          COUNT(CASE WHEN action_taken = 'complete' THEN 1 END) * 100.0 / 
          NULLIF(COUNT(*), 0) as rate
        FROM notification_history 
        WHERE shown_at >= ? 
        AND CAST((shown_at / 1000 / 3600) % 24 AS INTEGER) BETWEEN 6 AND 12
      ''', [thirtyDaysAgo]);
      
      final eveningResult = await db.rawQuery('''
        SELECT 
          COUNT(CASE WHEN action_taken = 'complete' THEN 1 END) * 100.0 / 
          NULLIF(COUNT(*), 0) as rate
        FROM notification_history 
        WHERE shown_at >= ? 
        AND CAST((shown_at / 1000 / 3600) % 24 AS INTEGER) BETWEEN 18 AND 23
      ''', [thirtyDaysAgo]);

      final morningRate = (morningResult.first['rate'] as num?)?.toDouble() ?? 0;
      final eveningRate = (eveningResult.first['rate'] as num?)?.toDouble() ?? 0;

      if (morningRate > eveningRate + 20 && morningRate > 0) {
        insights.add(
          '☀️ You complete ${morningRate.toStringAsFixed(0)}% of morning tasks but only '
          '${eveningRate.toStringAsFixed(0)}% of evening tasks. Schedule more in the morning!'
        );
      }

      // Most snoozed tasks
      final snoozedTasks = await db.rawQuery('''
        SELECT task_id, COUNT(*) as snooze_count 
        FROM snooze_history 
        WHERE snoozed_at >= ?
        GROUP BY task_id
        HAVING snooze_count >= 5
        ORDER BY snooze_count DESC
        LIMIT 3
      ''', [thirtyDaysAgo]);

      if (snoozedTasks.isNotEmpty) {
        final count = snoozedTasks.first['snooze_count'] as int;
        insights.add(
          '😴 You have ${snoozedTasks.length} tasks snoozed $count+ times. '
          'Consider breaking them down or removing them.'
        );
      }

      // Often rescheduled tasks
      final rescheduledTasks = await db.rawQuery('''
        SELECT task_id, COUNT(*) as reschedule_count 
        FROM reschedule_history 
        WHERE rescheduled_at >= ?
        GROUP BY task_id
        HAVING reschedule_count >= 3
        ORDER BY reschedule_count DESC
      ''', [thirtyDaysAgo]);

      if (rescheduledTasks.isNotEmpty) {
        insights.add(
          '📅 ${rescheduledTasks.length} tasks have been rescheduled 3+ times. '
          'These might need breaking down into smaller steps.'
        );
      }

      // Overall improvement
      final thisWeek = DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
      final lastWeek = DateTime.now().subtract(const Duration(days: 14)).millisecondsSinceEpoch;

      final thisWeekRate = await db.rawQuery('''
        SELECT COUNT(CASE WHEN action_taken = 'complete' THEN 1 END) * 100.0 / 
               NULLIF(COUNT(*), 0) as rate
        FROM notification_history WHERE shown_at >= ?
      ''', [thisWeek]);

      final lastWeekRate = await db.rawQuery('''
        SELECT COUNT(CASE WHEN action_taken = 'complete' THEN 1 END) * 100.0 / 
               NULLIF(COUNT(*), 0) as rate
        FROM notification_history 
        WHERE shown_at >= ? AND shown_at < ?
      ''', [lastWeek, thisWeek]);

      final thisRate = (thisWeekRate.first['rate'] as num?)?.toDouble() ?? 0;
      final lastRate = (lastWeekRate.first['rate'] as num?)?.toDouble() ?? 0;

      if (thisRate > lastRate + 5 && lastRate > 0) {
        insights.add(
          '🎉 Your completion rate improved by ${(thisRate - lastRate).toStringAsFixed(0)}% this week! Keep it up!'
        );
      }

      if (insights.isEmpty) {
        insights.add('📊 Keep using the app to see personalized insights!');
      }
    } catch (e) {
      developer.log('Failed to get insights: $e', name: 'NotificationAnalytics');
      insights.add('📊 Start completing tasks to see insights!');
    }

    return insights;
  }

  /// Clean up old analytics data (keep last 90 days)
  Future<void> cleanupOldData() async {
    try {
      final db = await SQLiteDatabase.instance.database;
      final cutoff = DateTime.now()
          .subtract(const Duration(days: 90))
          .millisecondsSinceEpoch;

      final deleted = await db.delete(
        'notification_history',
        where: 'shown_at < ?',
        whereArgs: [cutoff],
      );

      if (deleted > 0) {
        developer.log(
          'Cleaned up $deleted old notification records',
          name: 'NotificationAnalytics',
        );
      }
    } catch (e) {
      developer.log('Failed to cleanup: $e', name: 'NotificationAnalytics');
    }
  }
}
