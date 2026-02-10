/// Quiet Hours Service
/// 
/// Manages Do Not Disturb / Quiet Hours functionality.
/// Determines when notifications should be suppressed based on user settings.
library;

import 'dart:developer' as developer;
import '../../models/task.dart';
import '../settings_service.dart';

/// Service for managing quiet hours / DND functionality
class QuietHoursService {
  QuietHoursService._();
  static final QuietHoursService instance = QuietHoursService._();

  /// Check if current time is within quiet hours
  bool isQuietTime() {
    final settings = SettingsService().settings;
    if (!settings.quietHoursEnabled) return false;

    final now = DateTime.now();
    final currentHour = now.hour;
    final startHour = settings.quietHoursStart;
    final endHour = settings.quietHoursEnd;

    // Handle cases where quiet hours span midnight
    if (startHour > endHour) {
      // e.g., 22:00 to 08:00
      return currentHour >= startHour || currentHour < endHour;
    } else {
      // e.g., 23:00 to 06:00 (same day, rare but possible)
      return currentHour >= startHour && currentHour < endHour;
    }
  }

  /// Check if notification should be shown for a task
  /// Returns true if notification is allowed, false if should be blocked
  bool shouldShowNotification(Task task) {
    final settings = SettingsService().settings;
    
    // If notifications are disabled entirely
    if (!settings.notificationsEnabled) return false;

    // If not in quiet hours, allow all notifications
    if (!isQuietTime()) return true;

    // During quiet hours, only urgent tasks are allowed (if setting enabled)
    if (settings.allowUrgentDuringQuiet && task.priority == TaskPriority.urgent) {
      developer.log(
        'Allowing urgent task during quiet hours: ${task.title}',
        name: 'QuietHoursService',
      );
      return true;
    }

    developer.log(
      'Blocking notification during quiet hours: ${task.title}',
      name: 'QuietHoursService',
    );
    return false;
  }

  /// Get the time when quiet hours end
  DateTime? getQuietHoursEndTime() {
    final settings = SettingsService().settings;
    if (!settings.quietHoursEnabled) return null;

    final now = DateTime.now();
    final endHour = settings.quietHoursEnd;

    // Calculate end time
    DateTime endTime = DateTime(now.year, now.month, now.day, endHour);

    // If end time is in the past (quiet hours end was earlier today), it's tomorrow
    if (endTime.isBefore(now)) {
      endTime = endTime.add(const Duration(days: 1));
    }

    return endTime;
  }

  /// Get human-readable quiet hours status
  String getQuietHoursStatus() {
    final settings = SettingsService().settings;
    if (!settings.quietHoursEnabled) {
      return 'Disabled';
    }

    if (isQuietTime()) {
      final endTime = getQuietHoursEndTime();
      if (endTime != null) {
        final remaining = endTime.difference(DateTime.now());
        if (remaining.inHours > 0) {
          return 'Active (${remaining.inHours}h ${remaining.inMinutes % 60}m remaining)';
        } else {
          return 'Active (${remaining.inMinutes}m remaining)';
        }
      }
      return 'Active';
    }

    return '${settings.quietHoursStartFormatted} - ${settings.quietHoursEndFormatted}';
  }

  /// Check if sticky notification should be shown based on settings
  bool shouldUseSticky(Task task) {
    final settings = SettingsService().settings;
    if (!settings.stickyEnabled) return false;

    switch (settings.stickyMode) {
      case 'urgent':
        return task.priority == TaskPriority.urgent;
      case 'urgent_high':
        return task.priority == TaskPriority.urgent || 
               task.priority == TaskPriority.high;
      case 'all_overdue':
        return task.isOverdue;
      default:
        return task.priority == TaskPriority.urgent;
    }
  }

  /// Get description of sticky mode
  String getStickyModeDescription(String mode) {
    switch (mode) {
      case 'urgent':
        return 'Only urgent priority tasks';
      case 'urgent_high':
        return 'Urgent and high priority tasks';
      case 'all_overdue':
        return 'All overdue tasks';
      default:
        return 'Unknown';
    }
  }
}
