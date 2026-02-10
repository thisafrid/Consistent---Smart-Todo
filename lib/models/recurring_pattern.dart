import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

part 'recurring_pattern.g.dart';

/// Type of recurrence pattern
@HiveType(typeId: 2)
enum RecurrenceType {
  @HiveField(0)
  daily,
  @HiveField(1)
  weekly,
  @HiveField(2)
  monthly,
  @HiveField(3)
  yearly,
  @HiveField(4)
  custom,
}

/// Days of the week for recurring patterns
@HiveType(typeId: 3)
enum Weekday {
  @HiveField(0)
  monday,
  @HiveField(1)
  tuesday,
  @HiveField(2)
  wednesday,
  @HiveField(3)
  thursday,
  @HiveField(4)
  friday,
  @HiveField(5)
  saturday,
  @HiveField(6)
  sunday,
}

/// End condition for recurrence
@HiveType(typeId: 21)
enum RecurrenceEndCondition {
  @HiveField(0)
  never, // Repeat forever

  @HiveField(1)
  afterCount, // Stop after N occurrences

  @HiveField(2)
  untilDate, // Stop on specific date

  @HiveField(3)
  afterCompletion, // X days after completion (relative mode)
}

/// Represents a recurring schedule pattern for tasks
@HiveType(typeId: 1)
@immutable
class RecurringPattern {
  @HiveField(0)
  final RecurrenceType type;

  @HiveField(1)
  final int interval; // e.g., every 2 weeks

  @HiveField(2)
  final List<Weekday> weekdays; // For weekly: [monday, friday]

  @HiveField(3)
  final int? dayOfMonth; // For monthly: 15th

  @HiveField(4)
  final int? monthOfYear; // For yearly: 6 (June)

  @HiveField(5)
  final DateTime? endDate; // When recurrence stops (for untilDate)

  @HiveField(6)
  final int? occurrenceCount; // Deprecated - use maxOccurrences

  @HiveField(7)
  final String? originalPhrase; // "every Monday and Friday"

  // New fields for enhanced recurrence

  @HiveField(8)
  final RecurrenceEndCondition endCondition;

  @HiveField(9)
  final int? maxOccurrences; // For afterCount: stop after N times

  @HiveField(10)
  final int? weekPosition; // For "first Monday": 1-5, or -1 for last

  @HiveField(11)
  final int? completionBasedDays; // For afterCompletion: X days after done

  @HiveField(12)
  final bool isRelative; // Calculate next from completion date (not due date)

  const RecurringPattern({
    required this.type,
    this.interval = 1,
    this.weekdays = const [],
    this.dayOfMonth,
    this.monthOfYear,
    this.endDate,
    this.occurrenceCount,
    this.originalPhrase,
    this.endCondition = RecurrenceEndCondition.never,
    this.maxOccurrences,
    this.weekPosition,
    this.completionBasedDays,
    this.isRelative = false,
  });

  /// Creates pattern from natural language phrases
  factory RecurringPattern.fromPhrase(String phrase) {
    final lower = phrase.toLowerCase().trim();

    // Check for relative mode marker (Todoist's "every!" syntax)
    final isRelative = lower.contains('every!') || lower.contains('after completing');

    // Daily patterns
    if (lower == 'daily' || lower == 'every day' || lower == 'everyday') {
      return RecurringPattern(
        type: RecurrenceType.daily,
        originalPhrase: 'daily',
        isRelative: isRelative,
      );
    }

    // Weekday/weekend patterns
    if (lower.contains('weekday') || lower.contains('workday')) {
      return RecurringPattern(
        type: RecurrenceType.weekly,
        weekdays: const [
          Weekday.monday,
          Weekday.tuesday,
          Weekday.wednesday,
          Weekday.thursday,
          Weekday.friday,
        ],
        originalPhrase: 'weekdays',
        isRelative: isRelative,
      );
    }

    if (lower.contains('weekend')) {
      return RecurringPattern(
        type: RecurrenceType.weekly,
        weekdays: const [Weekday.saturday, Weekday.sunday],
        originalPhrase: 'weekends',
        isRelative: isRelative,
      );
    }

    // Weekly patterns
    final weekdayMatch = _parseWeekdays(lower);
    if (weekdayMatch.isNotEmpty) {
      return RecurringPattern(
        type: RecurrenceType.weekly,
        weekdays: weekdayMatch,
        originalPhrase: phrase,
        isRelative: isRelative,
      );
    }

    // "every N days/weeks/months"
    final intervalMatch =
        RegExp(r'every!?\s+(\d+)\s+(day|week|month|year)s?').firstMatch(lower);
    if (intervalMatch != null) {
      final interval = int.parse(intervalMatch.group(1)!);
      final unit = intervalMatch.group(2)!;
      return RecurringPattern(
        type: _unitToType(unit),
        interval: interval,
        originalPhrase: phrase,
        isRelative: isRelative,
      );
    }

    // "first/last Monday of month"
    final positionMatch = RegExp(
      r'(first|second|third|fourth|fifth|last)\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)',
    ).firstMatch(lower);
    if (positionMatch != null) {
      final position = _parsePosition(positionMatch.group(1)!);
      final weekday = _parseWeekday(positionMatch.group(2)!);
      return RecurringPattern(
        type: RecurrenceType.monthly,
        weekdays: weekday != null ? [weekday] : [],
        weekPosition: position,
        originalPhrase: phrase,
        isRelative: isRelative,
      );
    }

    // Monthly on specific day
    final monthlyMatch =
        RegExp(r'every\s+(\d+)(?:st|nd|rd|th)?').firstMatch(lower);
    if (monthlyMatch != null && lower.contains('month')) {
      return RecurringPattern(
        type: RecurrenceType.monthly,
        dayOfMonth: int.parse(monthlyMatch.group(1)!),
        originalPhrase: phrase,
        isRelative: isRelative,
      );
    }

    // Last day of month
    if (lower.contains('last day') && lower.contains('month')) {
      return RecurringPattern(
        type: RecurrenceType.monthly,
        dayOfMonth: -1, // -1 signals "last day"
        originalPhrase: 'last day of month',
        isRelative: isRelative,
      );
    }

    // After X days from completion
    final afterDaysMatch =
        RegExp(r'after\s+(\d+)\s+days?').firstMatch(lower);
    if (afterDaysMatch != null) {
      final days = int.parse(afterDaysMatch.group(1)!);
      return RecurringPattern(
        type: RecurrenceType.custom,
        endCondition: RecurrenceEndCondition.afterCompletion,
        completionBasedDays: days,
        isRelative: true,
        originalPhrase: phrase,
      );
    }

    // Default to custom if we can't parse
    return RecurringPattern(
      type: RecurrenceType.custom,
      originalPhrase: phrase,
      isRelative: isRelative,
    );
  }

  /// Factory for common patterns
  factory RecurringPattern.daily({int interval = 1, bool isRelative = false}) {
    return RecurringPattern(
      type: RecurrenceType.daily,
      interval: interval,
      isRelative: isRelative,
      originalPhrase: interval == 1 ? 'Daily' : 'Every $interval days',
    );
  }

  factory RecurringPattern.weekly({
    int interval = 1,
    List<Weekday> weekdays = const [],
    bool isRelative = false,
  }) {
    return RecurringPattern(
      type: RecurrenceType.weekly,
      interval: interval,
      weekdays: weekdays,
      isRelative: isRelative,
    );
  }

  factory RecurringPattern.monthly({
    int interval = 1,
    int? dayOfMonth,
    int? weekPosition,
    Weekday? weekday,
    bool isRelative = false,
  }) {
    return RecurringPattern(
      type: RecurrenceType.monthly,
      interval: interval,
      dayOfMonth: dayOfMonth,
      weekPosition: weekPosition,
      weekdays: weekday != null ? [weekday] : [],
      isRelative: isRelative,
    );
  }

  factory RecurringPattern.yearly({
    int interval = 1,
    int? monthOfYear,
    int? dayOfMonth,
    bool isRelative = false,
  }) {
    return RecurringPattern(
      type: RecurrenceType.yearly,
      interval: interval,
      monthOfYear: monthOfYear,
      dayOfMonth: dayOfMonth,
      isRelative: isRelative,
    );
  }

  static List<Weekday> _parseWeekdays(String text) {
    final weekdays = <Weekday>[];
    final patterns = {
      'monday': Weekday.monday,
      'mon': Weekday.monday,
      'tuesday': Weekday.tuesday,
      'tue': Weekday.tuesday,
      'tues': Weekday.tuesday,
      'wednesday': Weekday.wednesday,
      'wed': Weekday.wednesday,
      'thursday': Weekday.thursday,
      'thu': Weekday.thursday,
      'thur': Weekday.thursday,
      'friday': Weekday.friday,
      'fri': Weekday.friday,
      'saturday': Weekday.saturday,
      'sat': Weekday.saturday,
      'sunday': Weekday.sunday,
      'sun': Weekday.sunday,
    };

    for (final entry in patterns.entries) {
      if (text.contains(entry.key)) {
        weekdays.add(entry.value);
      }
    }
    return weekdays;
  }

  static Weekday? _parseWeekday(String text) {
    final lower = text.toLowerCase();
    const map = {
      'monday': Weekday.monday,
      'tuesday': Weekday.tuesday,
      'wednesday': Weekday.wednesday,
      'thursday': Weekday.thursday,
      'friday': Weekday.friday,
      'saturday': Weekday.saturday,
      'sunday': Weekday.sunday,
    };
    return map[lower];
  }

  static int _parsePosition(String text) {
    final lower = text.toLowerCase();
    const positions = {
      'first': 1,
      'second': 2,
      'third': 3,
      'fourth': 4,
      'fifth': 5,
      'last': -1,
    };
    return positions[lower] ?? 1;
  }

  static RecurrenceType _unitToType(String unit) {
    switch (unit) {
      case 'day':
        return RecurrenceType.daily;
      case 'week':
        return RecurrenceType.weekly;
      case 'month':
        return RecurrenceType.monthly;
      case 'year':
        return RecurrenceType.yearly;
      default:
        return RecurrenceType.custom;
    }
  }

  /// Get next occurrence date from a given date
  /// 
  /// [from] - The base date to calculate from (usually due date)
  /// [completionDate] - When task was completed (for relative mode)
  DateTime getNextOccurrence(DateTime from, {DateTime? completionDate}) {
    // For completion-based patterns, always use completion date
    if (endCondition == RecurrenceEndCondition.afterCompletion &&
        completionBasedDays != null) {
      final baseDate = completionDate ?? DateTime.now();
      return baseDate.add(Duration(days: completionBasedDays!));
    }

    // For relative mode, use completion date if provided
    final baseDate = (isRelative && completionDate != null) ? completionDate : from;

    switch (type) {
      case RecurrenceType.daily:
        return baseDate.add(Duration(days: interval));

      case RecurrenceType.weekly:
        if (weekdays.isEmpty) {
          return baseDate.add(Duration(days: 7 * interval));
        }
        // Find next matching weekday
        return _getNextWeekday(baseDate);

      case RecurrenceType.monthly:
        return _getNextMonthlyOccurrence(baseDate);

      case RecurrenceType.yearly:
        return _getNextYearlyOccurrence(baseDate);

      case RecurrenceType.custom:
        return baseDate.add(Duration(days: interval));
    }
  }

  DateTime _getNextWeekday(DateTime from) {
    if (weekdays.isEmpty) {
      return from.add(Duration(days: 7 * interval));
    }

    // Convert Weekday enum to int (1=Mon, 7=Sun)
    final targetDays = weekdays.map((w) => w.index + 1).toList()..sort();
    final currentWeekday = from.weekday;

    // Find next weekday in current week
    for (final targetDay in targetDays) {
      if (targetDay > currentWeekday) {
        return from.add(Duration(days: targetDay - currentWeekday));
      }
    }

    // Wrap to next week (considering interval)
    final daysToNextWeek = 7 - currentWeekday + targetDays.first;
    final additionalWeeks = (interval - 1) * 7;
    return from.add(Duration(days: daysToNextWeek + additionalWeeks));
  }

  DateTime _getNextMonthlyOccurrence(DateTime from) {
    var targetYear = from.year;
    var targetMonth = from.month + interval;

    // Handle year overflow
    while (targetMonth > 12) {
      targetMonth -= 12;
      targetYear++;
    }

    // Handle week position (first Monday, last Friday, etc.)
    if (weekPosition != null && weekdays.isNotEmpty) {
      return _getNthWeekdayOfMonth(targetYear, targetMonth);
    }

    // Handle day of month
    var targetDay = dayOfMonth ?? from.day;

    // Handle "last day of month"
    if (targetDay == -1) {
      return DateTime(targetYear, targetMonth + 1, 0); // Last day trick
    }

    // Handle days that don't exist in target month (e.g., 31 → 28)
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    if (targetDay > lastDayOfMonth) {
      targetDay = lastDayOfMonth;
    }

    return DateTime(
      targetYear,
      targetMonth,
      targetDay,
      from.hour,
      from.minute,
    );
  }

  DateTime _getNthWeekdayOfMonth(int year, int month) {
    final targetWeekday = weekdays.first.index + 1; // 1=Mon, 7=Sun
    final position = weekPosition!;

    if (position == -1) {
      // Last occurrence
      final lastDay = DateTime(year, month + 1, 0);
      var day = lastDay;
      while (day.weekday != targetWeekday) {
        day = day.subtract(const Duration(days: 1));
      }
      return day;
    }

    // Nth occurrence
    var count = 0;
    var day = DateTime(year, month, 1);
    while (count < position) {
      if (day.weekday == targetWeekday) {
        count++;
        if (count == position) return day;
      }
      day = day.add(const Duration(days: 1));
    }
    return day;
  }

  DateTime _getNextYearlyOccurrence(DateTime from) {
    final targetYear = from.year + interval;
    final targetMonth = monthOfYear ?? from.month;
    var targetDay = dayOfMonth ?? from.day;

    // Handle Feb 29 in non-leap years
    if (targetMonth == 2 && targetDay == 29) {
      if (!_isLeapYear(targetYear)) {
        targetDay = 28;
      }
    }

    return DateTime(targetYear, targetMonth, targetDay, from.hour, from.minute);
  }

  bool _isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }

  /// Check if series should continue
  bool shouldContinue(int currentCompletionCount) {
    switch (endCondition) {
      case RecurrenceEndCondition.never:
        return true;

      case RecurrenceEndCondition.afterCount:
        return currentCompletionCount < (maxOccurrences ?? 1);

      case RecurrenceEndCondition.untilDate:
        if (endDate == null) return true;
        return DateTime.now().isBefore(endDate!);

      case RecurrenceEndCondition.afterCompletion:
        return true; // Always continue for completion-based
    }
  }

  /// Get preview of next N occurrence dates
  List<DateTime> getPreviewDates(DateTime from, {int count = 5}) {
    final dates = <DateTime>[];
    var current = from;

    for (var i = 0; i < count; i++) {
      current = getNextOccurrence(current);
      dates.add(current);

      // Stop if we hit end conditions
      if (endCondition == RecurrenceEndCondition.afterCount &&
          maxOccurrences != null &&
          i + 1 >= maxOccurrences!) {
        break;
      }
      if (endCondition == RecurrenceEndCondition.untilDate &&
          endDate != null &&
          current.isAfter(endDate!)) {
        break;
      }
    }

    return dates;
  }

  /// Convert to human-readable string
  String toHumanReadable() {
    if (originalPhrase != null) return originalPhrase!;

    final prefix = isRelative ? 'Every! ' : 'Every ';
    String base;

    switch (type) {
      case RecurrenceType.daily:
        base = interval == 1 ? 'Daily' : '${prefix}$interval days';
        break;
      case RecurrenceType.weekly:
        if (weekdays.isNotEmpty) {
          final days = weekdays.map((w) => w.name.capitalize()).join(', ');
          base = '$prefix$days';
        } else {
          base = interval == 1 ? 'Weekly' : '${prefix}$interval weeks';
        }
        break;
      case RecurrenceType.monthly:
        if (weekPosition != null && weekdays.isNotEmpty) {
          final pos = _positionToString(weekPosition!);
          final day = weekdays.first.name.capitalize();
          base = '$pos $day of month';
        } else if (dayOfMonth == -1) {
          base = 'Last day of month';
        } else {
          final day = dayOfMonth ?? 1;
          base = interval == 1
              ? 'Monthly on the ${_ordinal(day)}'
              : '${prefix}$interval months';
        }
        break;
      case RecurrenceType.yearly:
        base = interval == 1 ? 'Yearly' : '${prefix}$interval years';
        break;
      case RecurrenceType.custom:
        if (completionBasedDays != null) {
          base = 'After $completionBasedDays days';
        } else {
          base = 'Custom';
        }
        break;
    }

    // Add end condition suffix
    if (endCondition == RecurrenceEndCondition.afterCount &&
        maxOccurrences != null) {
      base += ' ($maxOccurrences times)';
    } else if (endCondition == RecurrenceEndCondition.untilDate &&
        endDate != null) {
      base += ' (until ${_formatDate(endDate!)})';
    }

    return base;
  }

  String _positionToString(int position) {
    switch (position) {
      case 1:
        return 'First';
      case 2:
        return 'Second';
      case 3:
        return 'Third';
      case 4:
        return 'Fourth';
      case 5:
        return 'Fifth';
      case -1:
        return 'Last';
      default:
        return '';
    }
  }

  String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  RecurringPattern copyWith({
    RecurrenceType? type,
    int? interval,
    List<Weekday>? weekdays,
    int? dayOfMonth,
    int? monthOfYear,
    DateTime? endDate,
    int? occurrenceCount,
    String? originalPhrase,
    RecurrenceEndCondition? endCondition,
    int? maxOccurrences,
    int? weekPosition,
    int? completionBasedDays,
    bool? isRelative,
  }) {
    return RecurringPattern(
      type: type ?? this.type,
      interval: interval ?? this.interval,
      weekdays: weekdays ?? this.weekdays,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      endDate: endDate ?? this.endDate,
      occurrenceCount: occurrenceCount ?? this.occurrenceCount,
      originalPhrase: originalPhrase ?? this.originalPhrase,
      endCondition: endCondition ?? this.endCondition,
      maxOccurrences: maxOccurrences ?? this.maxOccurrences,
      weekPosition: weekPosition ?? this.weekPosition,
      completionBasedDays: completionBasedDays ?? this.completionBasedDays,
      isRelative: isRelative ?? this.isRelative,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.index,
    'interval': interval,
    'weekdays': weekdays.map((w) => w.index).toList(),
    'dayOfMonth': dayOfMonth,
    'monthOfYear': monthOfYear,
    'endDate': endDate?.toIso8601String(),
    'occurrenceCount': occurrenceCount,
    'originalPhrase': originalPhrase,
    'endCondition': endCondition.index,
    'maxOccurrences': maxOccurrences,
    'weekPosition': weekPosition,
    'completionBasedDays': completionBasedDays,
    'isRelative': isRelative,
  };

  factory RecurringPattern.fromJson(Map<String, dynamic> json) {
    return RecurringPattern(
      type: RecurrenceType.values[json['type'] as int],
      interval: json['interval'] as int? ?? 1,
      weekdays:
          (json['weekdays'] as List?)
              ?.map((e) => Weekday.values[e as int])
              .toList() ??
          [],
      dayOfMonth: json['dayOfMonth'] as int?,
      monthOfYear: json['monthOfYear'] as int?,
      endDate:
          json['endDate'] != null
              ? DateTime.parse(json['endDate'] as String)
              : null,
      occurrenceCount: json['occurrenceCount'] as int?,
      originalPhrase: json['originalPhrase'] as String?,
      endCondition: json['endCondition'] != null
          ? RecurrenceEndCondition.values[json['endCondition'] as int]
          : RecurrenceEndCondition.never,
      maxOccurrences: json['maxOccurrences'] as int?,
      weekPosition: json['weekPosition'] as int?,
      completionBasedDays: json['completionBasedDays'] as int?,
      isRelative: json['isRelative'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringPattern &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          interval == other.interval &&
          listEquals(weekdays, other.weekdays) &&
          dayOfMonth == other.dayOfMonth &&
          endCondition == other.endCondition &&
          maxOccurrences == other.maxOccurrences &&
          isRelative == other.isRelative &&
          originalPhrase == other.originalPhrase;

  @override
  int get hashCode => Object.hash(
    type, 
    interval, 
    dayOfMonth, 
    endCondition,
    maxOccurrences,
    isRelative,
    originalPhrase,
  );

  @override
  String toString() => 'RecurringPattern(${toHumanReadable()})';
}

extension StringCapitalize on String {
  String capitalize() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
