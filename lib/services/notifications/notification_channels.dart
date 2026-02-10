/// Notification Channel Configurations
///
/// Centralized configuration for Android notification channels and iOS categories.
/// Defines importance levels, sounds, vibration patterns, and action buttons.
library;

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Types of notification channels based on task priority
enum NotificationChannelType { urgent, highPriority, regular }

/// Notification channel configurations
class NotificationChannels {
  NotificationChannels._();

  // ========== Android Notification Channels ==========

  /// Channel for urgent tasks (cannot-miss, sticky)
  static final AndroidNotificationChannel urgentChannel =
      AndroidNotificationChannel(
        'urgent_sticky_v2',
        'Urgent Task Reminders',
        description: 'Cannot-miss tasks (stays until completed)',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([
          0,
          500,
          200,
          500,
        ]), // Long pattern
        ledColor: Color(0xFFFF5252), // Red
        showBadge: true,
        enableLights: true,
      );

  /// Channel for high priority tasks (sticky when due soon)
  static final AndroidNotificationChannel highPriorityChannel =
      AndroidNotificationChannel(
        'high_priority_sticky_v2',
        'Important Task Reminders',
        description: 'High priority task notifications',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([
          0,
          300,
          100,
          300,
        ]), // Medium pattern
        ledColor: Color(0xFFFFA726), // Orange
        showBadge: true,
        enableLights: true,
      );

  /// Channel for regular tasks
  static final AndroidNotificationChannel regularChannel =
      AndroidNotificationChannel(
        'regular_tasks',
        'Task Reminders',
        description: 'Regular task notifications',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 200]), // Short pattern
        showBadge: true,
      );

  // ========== Android Notification Actions ==========

  /// Complete action button
  static const AndroidNotificationAction completeAction =
      AndroidNotificationAction(
        'complete_task',
        '✓ Complete',
        showsUserInterface: false,
        cancelNotification: true,
      );

  /// Snooze action button (for future parts)
  static const AndroidNotificationAction snoozeAction =
      AndroidNotificationAction(
        'snooze_task',
        '⏰ Snooze',
        showsUserInterface: false,
        cancelNotification: false,
      );

  /// Reschedule action button (for future parts)
  static const AndroidNotificationAction rescheduleAction =
      AndroidNotificationAction(
        'reschedule_task',
        '📅 Reschedule',
        showsUserInterface: true,
        cancelNotification: false,
      );

  // ========== iOS Notification Categories ==========

  /// Category for urgent tasks
  static final DarwinNotificationCategory urgentCategory =
      DarwinNotificationCategory(
        'URGENT_TASK',
        actions: [
          DarwinNotificationAction.plain(
            'complete_task',
            '✓ Complete',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.destructive,
            },
          ),
          DarwinNotificationAction.plain(
            'snooze_task',
            '⏰ Snooze',
          ),
          DarwinNotificationAction.plain(
            'reschedule_task',
            '📅 Reschedule',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.customDismissAction,
        },
      );

  /// Category for high priority tasks
  static final DarwinNotificationCategory highPriorityCategory =
      DarwinNotificationCategory(
        'HIGH_PRIORITY_TASK',
        actions: [
          DarwinNotificationAction.plain('complete_task', '✓ Complete'),
          DarwinNotificationAction.plain('snooze_task', '⏰ Snooze'),
          DarwinNotificationAction.plain(
            'reschedule_task',
            '📅 Reschedule',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
        ],
      );

  /// Category for regular tasks
  static final DarwinNotificationCategory regularCategory =
      DarwinNotificationCategory(
        'REGULAR_TASK',
        actions: [
          DarwinNotificationAction.plain('complete_task', '✓ Complete'),
          DarwinNotificationAction.plain('snooze_task', '⏰ Snooze'),
          DarwinNotificationAction.plain(
            'reschedule_task',
            '📅 Reschedule',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
        ],
      );

  // ========== Helper Methods ==========

  /// Get Android channel for a specific type
  static AndroidNotificationChannel getAndroidChannel(
    NotificationChannelType type,
  ) {
    switch (type) {
      case NotificationChannelType.urgent:
        return urgentChannel;
      case NotificationChannelType.highPriority:
        return highPriorityChannel;
      case NotificationChannelType.regular:
        return regularChannel;
    }
  }

  /// Get iOS category ID for a specific type
  static String getIOSCategoryId(NotificationChannelType type) {
    switch (type) {
      case NotificationChannelType.urgent:
        return 'URGENT_TASK';
      case NotificationChannelType.highPriority:
        return 'HIGH_PRIORITY_TASK';
      case NotificationChannelType.regular:
        return 'REGULAR_TASK';
    }
  }

  /// Get all Android channels as a list
  static List<AndroidNotificationChannel> getAllAndroidChannels() {
    return [urgentChannel, highPriorityChannel, regularChannel];
  }

  /// Get all iOS categories as a list
  static List<DarwinNotificationCategory> getAllIOSCategories() {
    return [urgentCategory, highPriorityCategory, regularCategory];
  }

  /// Get priority color as int (for Android notification color)
  static int getPriorityColor(NotificationChannelType type) {
    switch (type) {
      case NotificationChannelType.urgent:
        return 0xFFFF5252; // Red
      case NotificationChannelType.highPriority:
        return 0xFFFFA726; // Orange
      case NotificationChannelType.regular:
        return 0xFF2196F3; // Blue
    }
  }

  /// Get priority emoji
  static String getPriorityEmoji(NotificationChannelType type) {
    switch (type) {
      case NotificationChannelType.urgent:
        return '🚨';
      case NotificationChannelType.highPriority:
        return '⚠️';
      case NotificationChannelType.regular:
        return '📋';
    }
  }
}
