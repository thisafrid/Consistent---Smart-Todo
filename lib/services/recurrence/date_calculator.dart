/// Date Calculator - Utility for edge case date math
/// 
/// Handles complex date calculations for recurring patterns including:
/// - Monthly day overflow (31st → Feb 28)
/// - Leap year Feb 29 handling
/// - Nth weekday of month (first Monday, last Friday)
/// - Next valid weekday from a list
library;

/// Utility class for date calculations used in recurring task patterns
class DateCalculator {
  const DateCalculator._();

  /// Get a valid day for a given month
  /// 
  /// If the preferred day exceeds the month's days, returns the last day.
  /// Example: getValidDayInMonth(2024, 2, 31) → Feb 29 (leap year)
  ///          getValidDayInMonth(2023, 2, 31) → Feb 28 (non-leap year)
  static DateTime getValidDayInMonth(int year, int month, int preferredDay, {
    int hour = 0,
    int minute = 0,
  }) {
    // Handle year overflow
    while (month > 12) {
      month -= 12;
      year++;
    }
    while (month < 1) {
      month += 12;
      year--;
    }

    // Get last day of the target month
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    final actualDay = preferredDay > lastDayOfMonth ? lastDayOfMonth : preferredDay;
    
    return DateTime(year, month, actualDay, hour, minute);
  }

  /// Get the nth weekday of a specific month
  /// 
  /// [weekday] - 1 = Monday, 7 = Sunday
  /// [position] - 1 = first, 2 = second, ... 5 = fifth, -1 = last
  /// 
  /// Example: getNthWeekdayOfMonth(2024, 1, 1, 1) → First Monday of Jan 2024
  ///          getNthWeekdayOfMonth(2024, 1, 5, -1) → Last Friday of Jan 2024
  static DateTime getNthWeekdayOfMonth(int year, int month, int weekday, int position, {
    int hour = 0,
    int minute = 0,
  }) {
    if (position == -1) {
      // Last occurrence
      return _getLastWeekdayOfMonth(year, month, weekday, hour: hour, minute: minute);
    }

    // Find the first occurrence of the weekday
    var current = DateTime(year, month, 1);
    while (current.weekday != weekday) {
      current = current.add(const Duration(days: 1));
    }

    // Move to nth occurrence
    current = current.add(Duration(days: (position - 1) * 7));

    // Verify still in same month
    if (current.month != month) {
      // If requested position doesn't exist, return last occurrence
      return _getLastWeekdayOfMonth(year, month, weekday, hour: hour, minute: minute);
    }

    return DateTime(year, month, current.day, hour, minute);
  }

  static DateTime _getLastWeekdayOfMonth(int year, int month, int weekday, {
    int hour = 0,
    int minute = 0,
  }) {
    // Start from last day of month
    var current = DateTime(year, month + 1, 0);
    while (current.weekday != weekday) {
      current = current.subtract(const Duration(days: 1));
    }
    return DateTime(year, month, current.day, hour, minute);
  }

  /// Get the next occurrence of any weekday in a list
  /// 
  /// [targetWeekdays] - List of weekday integers (1 = Monday, 7 = Sunday)
  /// [interval] - Weeks between occurrences (1 = every week)
  /// 
  /// Example: getNextWeekday(today, [1, 3, 5]) → Next Mon, Wed, or Fri
  static DateTime getNextWeekday(DateTime from, List<int> targetWeekdays, {
    int intervalWeeks = 1,
  }) {
    if (targetWeekdays.isEmpty) {
      return from.add(Duration(days: 7 * intervalWeeks));
    }

    final sortedDays = List<int>.from(targetWeekdays)..sort();
    final currentWeekday = from.weekday;

    // Check for next occurrence in current week
    for (final targetDay in sortedDays) {
      if (targetDay > currentWeekday) {
        final daysUntil = targetDay - currentWeekday;
        return DateTime(
          from.year, from.month, from.day + daysUntil,
          from.hour, from.minute,
        );
      }
    }

    // Move to next week cycle
    final daysToFirstTarget = 7 - currentWeekday + sortedDays.first;
    final additionalDays = (intervalWeeks - 1) * 7;
    
    return DateTime(
      from.year, from.month, from.day + daysToFirstTarget + additionalDays,
      from.hour, from.minute,
    );
  }

  /// Handle leap year for Feb 29 patterns
  /// 
  /// If the year is not a leap year and the pattern is Feb 29,
  /// returns Feb 28 instead.
  static DateTime handleLeapYear(int year, int preferredMonth, int preferredDay, {
    int hour = 0,
    int minute = 0,
  }) {
    if (preferredMonth == 2 && preferredDay == 29) {
      if (!isLeapYear(year)) {
        return DateTime(year, 2, 28, hour, minute);
      }
    }
    return DateTime(year, preferredMonth, preferredDay, hour, minute);
  }

  /// Check if a year is a leap year
  static bool isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }

  /// Get the last day of a month
  static int lastDayOfMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Get next valid occurrence, skipping to future if overdue
  /// 
  /// If a recurring task is overdue, this calculates the next occurrence
  /// that is in the future, skipping any missed occurrences.
  static DateTime skipToNextValidDate(
    DateTime now,
    DateTime Function(DateTime from) calculateNext, {
    int maxIterations = 100,
  }) {
    var candidate = calculateNext(now);
    var iterations = 0;

    // Keep calculating until we find a date in the future
    while (candidate.isBefore(now) && iterations < maxIterations) {
      candidate = calculateNext(candidate);
      iterations++;
    }

    return candidate;
  }

  /// Calculate days between two dates
  static int daysBetween(DateTime from, DateTime to) {
    final fromDate = DateTime(from.year, from.month, from.day);
    final toDate = DateTime(to.year, to.month, to.day);
    return toDate.difference(fromDate).inDays;
  }

  /// Check if two dates are the same day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Get start of day
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Get end of day
  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59);
  }
}
