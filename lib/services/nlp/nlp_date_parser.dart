/// NLP Date Parser - Parses date expressions from natural language
///
/// Supports:
/// - Relative dates: today, tomorrow, yesterday
/// - Weekdays: monday-sunday, next monday
/// - Absolute dates: 15 dec, dec 15, 15/12, 12/15
/// - Relative expressions: next week, this week
library;

/// Result of date parsing
class DateParseResult {
  final DateTime? date;
  final double confidence;
  final String matchedText;
  final bool isRecurring;
  final List<int>? recurringWeekdays; // 1=Mon, 7=Sun

  const DateParseResult({
    this.date,
    required this.confidence,
    required this.matchedText,
    this.isRecurring = false,
    this.recurringWeekdays,
  });

  bool get hasDate => date != null || isRecurring;

  factory DateParseResult.none() => const DateParseResult(
    confidence: 0,
    matchedText: '',
  );
}

/// Parses date expressions from text
class NLPDateParser {
  // Weekday mappings (1=Monday, 7=Sunday per DateTime.weekday)
  static const Map<String, int> _weekdays = {
    'monday': 1,
    'tuesday': 2,
    'wednesday': 3,
    'thursday': 4,
    'friday': 5,
    'saturday': 6,
    'sunday': 7,
  };

  // Month mappings
  static const Map<String, int> _months = {
    'jan': 1, 'january': 1,
    'feb': 2, 'february': 2,
    'mar': 3, 'march': 3,
    'apr': 4, 'april': 4,
    'may': 5,
    'jun': 6, 'june': 6,
    'jul': 7, 'july': 7,
    'aug': 8, 'august': 8,
    'sep': 9, 'sept': 9, 'september': 9,
    'oct': 10, 'october': 10,
    'nov': 11, 'november': 11,
    'dec': 12, 'december': 12,
  };

  // Pre-compiled patterns
  static final _absoluteDatePattern1 = RegExp(
    r'(\d{1,2})\s*(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)\w*(?:\s*(\d{4}))?',
    caseSensitive: false,
  );
  static final _absoluteDatePattern2 = RegExp(
    r'(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)\w*\s*(\d{1,2})(?:st|nd|rd|th)?(?:\s*(\d{4}))?',
    caseSensitive: false,
  );
  static final _slashDatePattern = RegExp(r'(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?');

  /// Parse a text fragment for date information
  DateParseResult parse(String text, {DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    final lower = text.toLowerCase().trim();

    // Try each pattern in order of specificity

    // 1. Relative dates (highest confidence)
    final relativeResult = _parseRelativeDate(lower, now);
    if (relativeResult.hasDate) return relativeResult;

    // 2. Weekday with "next" prefix
    final nextWeekdayResult = _parseNextWeekday(lower, now);
    if (nextWeekdayResult.hasDate) return nextWeekdayResult;

    // 3. Simple weekday
    final weekdayResult = _parseWeekday(lower, now);
    if (weekdayResult.hasDate) return weekdayResult;

    // 4. Absolute dates (e.g., "15 dec", "dec 15")
    final absoluteResult = _parseAbsoluteDate(lower, now);
    if (absoluteResult.hasDate) return absoluteResult;

    // 5. Slash dates (e.g., "15/12", "12/15")
    final slashResult = _parseSlashDate(lower, now);
    if (slashResult.hasDate) return slashResult;

    return DateParseResult.none();
  }

  /// Parse multiple weekdays for recurring patterns
  DateParseResult parseMultipleWeekdays(List<String> texts, {DateTime? referenceDate}) {
    final weekdays = <int>[];
    String matchedText = '';

    for (final text in texts) {
      final lower = text.toLowerCase().replaceAll('-', '');
      for (final entry in _weekdays.entries) {
        if (lower.contains(entry.key) || lower.contains(entry.key.substring(0, 3))) {
          weekdays.add(entry.value);
          matchedText += '$text ';
        }
      }
    }

    if (weekdays.length > 1) {
      // Sort weekdays
      weekdays.sort();
      return DateParseResult(
        date: _getNextWeekday(weekdays.first, referenceDate ?? DateTime.now()),
        confidence: 0.9,
        matchedText: matchedText.trim(),
        isRecurring: true,
        recurringWeekdays: weekdays,
      );
    }

    return DateParseResult.none();
  }

  DateParseResult _parseRelativeDate(String text, DateTime now) {
    if (text == 'today' || text == '-today') {
      return DateParseResult(
        date: DateTime(now.year, now.month, now.day),
        confidence: 1.0,
        matchedText: text,
      );
    }

    if (text == 'tomorrow' || text == '-tomorrow') {
      return DateParseResult(
        date: DateTime(now.year, now.month, now.day + 1),
        confidence: 1.0,
        matchedText: text,
      );
    }

    if (text == 'yesterday' || text == '-yesterday') {
      return DateParseResult(
        date: DateTime(now.year, now.month, now.day - 1),
        confidence: 1.0,
        matchedText: text,
      );
    }

    if (text == 'tonight' || text == '-tonight') {
      return DateParseResult(
        date: DateTime(now.year, now.month, now.day),
        confidence: 1.0,
        matchedText: text,
      );
    }

    // Handle "next week"
    if (text.contains('next week') || text.contains('next-week')) {
      final daysUntilMonday = (8 - now.weekday) % 7;
      final nextMonday = now.add(Duration(days: daysUntilMonday == 0 ? 7 : daysUntilMonday));
      return DateParseResult(
        date: DateTime(nextMonday.year, nextMonday.month, nextMonday.day),
        confidence: 0.9,
        matchedText: text,
      );
    }

    // Handle "this week" (assume next business day)
    if (text.contains('this week') || text.contains('this-week')) {
      var target = now;
      if (now.weekday >= 5) {
        // Weekend, go to Monday
        target = now.add(Duration(days: 8 - now.weekday));
      } else {
        target = now.add(const Duration(days: 1));
      }
      return DateParseResult(
        date: DateTime(target.year, target.month, target.day),
        confidence: 0.8,
        matchedText: text,
      );
    }

    return DateParseResult.none();
  }

  DateParseResult _parseNextWeekday(String text, DateTime now) {
    for (final entry in _weekdays.entries) {
      final pattern = RegExp('next[-\\s]?${entry.key}', caseSensitive: false);
      if (pattern.hasMatch(text)) {
        var target = now;
        // Find next occurrence
        do {
          target = target.add(const Duration(days: 1));
        } while (target.weekday != entry.value);
        // Add another week since "next" implies after this week
        if (target.difference(now).inDays < 7) {
          target = target.add(const Duration(days: 7));
        }
        return DateParseResult(
          date: DateTime(target.year, target.month, target.day),
          confidence: 0.95,
          matchedText: text,
        );
      }
    }
    return DateParseResult.none();
  }

  DateParseResult _parseWeekday(String text, DateTime now) {
    final cleanText = text.replaceAll('-', '');
    
    for (final entry in _weekdays.entries) {
      if (cleanText == entry.key || cleanText == entry.key.substring(0, 3)) {
        final target = _getNextWeekday(entry.value, now);
        return DateParseResult(
          date: target,
          confidence: 0.85,
          matchedText: text,
        );
      }
    }
    return DateParseResult.none();
  }

  DateParseResult _parseAbsoluteDate(String text, DateTime now) {
    // Pattern 1: "15 dec" or "15 december 2025"
    var match = _absoluteDatePattern1.firstMatch(text);
    if (match != null) {
      final day = int.parse(match.group(1)!);
      final monthStr = match.group(2)!.toLowerCase();
      final month = _months[monthStr] ?? _months[monthStr.substring(0, 3)]!;
      var year = match.group(3) != null ? int.parse(match.group(3)!) : now.year;

      // If date is in the past, assume next year
      var date = DateTime(year, month, day);
      if (date.isBefore(now)) {
        date = DateTime(year + 1, month, day);
      }

      return DateParseResult(
        date: date,
        confidence: 0.95,
        matchedText: match.group(0)!,
      );
    }

    // Pattern 2: "dec 15" or "december 15 2025"
    match = _absoluteDatePattern2.firstMatch(text);
    if (match != null) {
      final monthStr = match.group(1)!.toLowerCase();
      final month = _months[monthStr] ?? _months[monthStr.substring(0, 3)]!;
      final day = int.parse(match.group(2)!);
      var year = match.group(3) != null ? int.parse(match.group(3)!) : now.year;

      var date = DateTime(year, month, day);
      if (date.isBefore(now)) {
        date = DateTime(year + 1, month, day);
      }

      return DateParseResult(
        date: date,
        confidence: 0.95,
        matchedText: match.group(0)!,
      );
    }

    return DateParseResult.none();
  }

  DateParseResult _parseSlashDate(String text, DateTime now) {
    final match = _slashDatePattern.firstMatch(text);
    if (match == null) return DateParseResult.none();

    final part1 = int.parse(match.group(1)!);
    final part2 = int.parse(match.group(2)!);
    var year = match.group(3) != null
        ? int.parse(match.group(3)!)
        : now.year;

    if (year < 100) year += 2000;

    int day, month;
    // Determine if format is DD/MM or MM/DD
    // Use DD/MM for values > 12, otherwise prefer DD/MM (common in India)
    if (part1 > 12) {
      day = part1;
      month = part2;
    } else if (part2 > 12) {
      day = part2;
      month = part1;
    } else {
      // Both could be day or month, prefer DD/MM format
      day = part1;
      month = part2;
    }

    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return DateParseResult.none();
    }

    var date = DateTime(year, month, day);
    if (date.isBefore(now) && match.group(3) == null) {
      date = DateTime(year + 1, month, day);
    }

    return DateParseResult(
      date: date,
      confidence: 0.8, // Lower confidence due to format ambiguity
      matchedText: match.group(0)!,
    );
  }

  DateTime _getNextWeekday(int weekday, DateTime from) {
    var target = from;
    do {
      target = target.add(const Duration(days: 1));
    } while (target.weekday != weekday);
    return DateTime(target.year, target.month, target.day);
  }
}
