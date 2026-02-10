/// NLP Time Parser - Parses time expressions from natural language
///
/// Supports:
/// - Numeric times: 9am, 9:30pm, 14:00
/// - Named times: noon, midnight, morning, afternoon, evening
/// - Relative times: "2 hours from now"
/// - Time ranges: "1pm to 2pm", "1pm-2pm"
library;

/// Result of time parsing
class TimeParseResult {
  final int? hour;
  final int? minute;
  final int? endHour;
  final int? endMinute;
  final double confidence;
  final String matchedText;
  final bool isRange;

  const TimeParseResult({
    this.hour,
    this.minute,
    this.endHour,
    this.endMinute,
    required this.confidence,
    required this.matchedText,
    this.isRange = false,
  });

  bool get hasTime => hour != null;
  bool get hasEndTime => endHour != null;

  factory TimeParseResult.none() => const TimeParseResult(
    confidence: 0,
    matchedText: '',
  );
}

/// Parses time expressions from text
class NLPTimeParser {
  // Named time defaults (24-hour format)
  static const Map<String, int> _namedTimes = {
    'midnight': 0,
    'noon': 12,
    'morning': 8,
    'afternoon': 14,
    'evening': 18,
    'night': 21,
    'eod': 17, // End of day
    'cod': 17, // Close of day
  };

  // Pre-compiled patterns
  static final _standardTimePattern = RegExp(
    r'(\d{1,2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.)?',
    caseSensitive: false,
  );
  static final _militaryTimePattern = RegExp(r'(\d{2}):(\d{2})');
  static final _relativeTimePattern = RegExp(
    r'(\d+)\s*(hour|hr|h|minute|min|m)s?\s*(from\s*now|later)',
    caseSensitive: false,
  );
  static final _timeRangePattern = RegExp(
    r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\s*(?:to|-)\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm)?',
    caseSensitive: false,
  );

  /// Parse a text fragment for time information
  TimeParseResult parse(String text, {DateTime? referenceTime}) {
    final now = referenceTime ?? DateTime.now();
    final lower = text.toLowerCase().trim().replaceAll('-', '');

    // 1. Check for time ranges first
    final rangeResult = _parseTimeRange(text);
    if (rangeResult.hasTime) return rangeResult;

    // 2. Check for relative times ("2 hours from now")
    final relativeResult = _parseRelativeTime(text, now);
    if (relativeResult.hasTime) return relativeResult;

    // 3. Check for named times
    final namedResult = _parseNamedTime(lower);
    if (namedResult.hasTime) return namedResult;

    // 4. Check for standard time formats
    final standardResult = _parseStandardTime(text);
    if (standardResult.hasTime) return standardResult;

    return TimeParseResult.none();
  }

  TimeParseResult _parseTimeRange(String text) {
    final match = _timeRangePattern.firstMatch(text);
    if (match == null) return TimeParseResult.none();

    var startHour = int.parse(match.group(1)!);
    final startMinute = match.group(2) != null ? int.parse(match.group(2)!) : 0;
    final startPeriod = match.group(3)?.toLowerCase();

    var endHour = int.parse(match.group(4)!);
    final endMinute = match.group(5) != null ? int.parse(match.group(5)!) : 0;
    final endPeriod = match.group(6)?.toLowerCase();

    // Convert to 24-hour format
    startHour = _to24Hour(startHour, startPeriod ?? endPeriod);
    endHour = _to24Hour(endHour, endPeriod ?? startPeriod);

    // If end time is before start time, assume PM for end
    if (endHour < startHour && endHour < 12) {
      endHour += 12;
    }

    return TimeParseResult(
      hour: startHour,
      minute: startMinute,
      endHour: endHour,
      endMinute: endMinute,
      confidence: 0.95,
      matchedText: match.group(0)!,
      isRange: true,
    );
  }

  TimeParseResult _parseRelativeTime(String text, DateTime now) {
    final match = _relativeTimePattern.firstMatch(text);
    if (match == null) return TimeParseResult.none();

    final amount = int.parse(match.group(1)!);
    final unit = match.group(2)!.toLowerCase();

    int minutesToAdd;
    if (unit.startsWith('h')) {
      minutesToAdd = amount * 60;
    } else {
      minutesToAdd = amount;
    }

    final targetTime = now.add(Duration(minutes: minutesToAdd));

    return TimeParseResult(
      hour: targetTime.hour,
      minute: targetTime.minute,
      confidence: 0.9,
      matchedText: match.group(0)!,
    );
  }

  TimeParseResult _parseNamedTime(String text) {
    for (final entry in _namedTimes.entries) {
      if (text == entry.key) {
        return TimeParseResult(
          hour: entry.value,
          minute: 0,
          confidence: 0.95,
          matchedText: text,
        );
      }
    }
    return TimeParseResult.none();
  }

  TimeParseResult _parseStandardTime(String text) {
    // Try military time first (more specific)
    var match = _militaryTimePattern.firstMatch(text);
    if (match != null) {
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      if (hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
        return TimeParseResult(
          hour: hour,
          minute: minute,
          confidence: 1.0,
          matchedText: match.group(0)!,
        );
      }
    }

    // Standard time with optional am/pm
    match = _standardTimePattern.firstMatch(text);
    if (match != null) {
      var hour = int.parse(match.group(1)!);
      final minute = match.group(2) != null ? int.parse(match.group(2)!) : 0;
      final period = match.group(3)?.toLowerCase();

      // Validate
      if (hour > 24 || minute >= 60) return TimeParseResult.none();

      // Convert to 24-hour
      hour = _to24Hour(hour, period);

      return TimeParseResult(
        hour: hour,
        minute: minute,
        confidence: period != null ? 1.0 : 0.7, // Lower confidence without am/pm
        matchedText: match.group(0)!,
      );
    }

    return TimeParseResult.none();
  }

  /// Convert to 24-hour format
  int _to24Hour(int hour, String? period) {
    if (period == null) {
      // No period specified - make smart assumptions
      // Times 1-7 are likely PM, 8-12 are ambiguous
      if (hour >= 1 && hour <= 7) {
        return hour + 12;
      }
      return hour;
    }

    if (period.startsWith('p')) {
      // PM
      if (hour < 12) return hour + 12;
    } else if (period.startsWith('a')) {
      // AM
      if (hour == 12) return 0;
    }
    return hour;
  }
}
