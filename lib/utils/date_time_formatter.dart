import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateTimeFormatter {
  /// Formats date and time into a user-friendly string
  /// 
  /// Format:
  /// - Date only: "d-M-yyyy" or Relative (Today, Tomorrow, etc.)
  /// - Date + Time: "d-M-yyyy at h:mm a"
  /// 
  /// Examples:
  /// - "Today at 3:00 PM"
  /// - "12-1-2026"
  /// - "12-1-2026 at 3:00 PM"
  static String formatTaskDateTime(DateTime? date, TimeOfDay? time) {
    if (date == null) return '';

    final dateStr = formatDate(date);
    
    if (time == null) {
      return dateStr;
    }

    final timeStr = formatTime(time);
    return '$dateStr at $timeStr';
  }

  static String formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == -1) return 'Yesterday';
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    
    // Within next 7 days, show weekday if it's in the future
    // Using weekday logic for dates within the current week scope
    if (diff > 1 && diff < 7) {
      return DateFormat('EEEE').format(date); // e.g., "Monday"
    }

    // Default format: d-M-yyyy (e.g., 12-1-2026)
    return DateFormat('d-M-yyyy').format(date);
  }

  static String formatTime(TimeOfDay time) {
    // Current date is arbitrary, we just need to format the time
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    return DateFormat('h:mm a').format(dt);
  }
}
