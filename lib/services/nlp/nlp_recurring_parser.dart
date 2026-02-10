/// NLP Recurring Parser - Parses recurring patterns from natural language
///
/// Supports:
/// - Simple patterns: -daily, -weekly, -monthly, -yearly
/// - Weekday patterns: -every-monday, -mon-wed-fri
/// - Workday patterns: -repeat-weekdays, -repeat-workdays
/// - Monthly patterns: -every-15th
/// - Complex: "from monday to friday", "until jan 15"
library;

/// Types of recurring patterns
enum RecurrenceFrequency {
  daily,
  weekly,
  monthly,
  yearly,
  custom,
}

/// Result of recurring pattern parsing
class RecurringParseResult {
  final RecurrenceFrequency? frequency;
  final List<int> weekdays; // 1=Mon, 7=Sun
  final int? dayOfMonth; // For monthly (e.g., 15th)
  final DateTime? untilDate;
  final int interval; // Every N days/weeks/etc.
  final double confidence;
  final String matchedText;

  const RecurringParseResult({
    this.frequency,
    this.weekdays = const [],
    this.dayOfMonth,
    this.untilDate,
    this.interval = 1,
    required this.confidence,
    required this.matchedText,
  });

  bool get isRecurring => frequency != null || weekdays.isNotEmpty;
  bool get isWeekdayPattern => weekdays.isNotEmpty;

  factory RecurringParseResult.none() => const RecurringParseResult(
    confidence: 0,
    matchedText: '',
  );

  /// Generate human-readable description
  String toHumanReadable() {
    if (weekdays.isNotEmpty) {
      final dayNames = weekdays.map(_weekdayName).join(', ');
      return 'Every $dayNames';
    }

    if (dayOfMonth != null) {
      return 'Every ${_ordinal(dayOfMonth!)} of the month';
    }

    return switch (frequency) {
      RecurrenceFrequency.daily => interval == 1 ? 'Daily' : 'Every $interval days',
      RecurrenceFrequency.weekly => interval == 1 ? 'Weekly' : 'Every $interval weeks',
      RecurrenceFrequency.monthly => interval == 1 ? 'Monthly' : 'Every $interval months',
      RecurrenceFrequency.yearly => interval == 1 ? 'Yearly' : 'Every $interval years',
      _ => 'Custom',
    };
  }

  static String _weekdayName(int day) {
    const names = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[day];
  }

  static String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }
}

/// Parses recurring patterns from text
class NLPRecurringParser {
  // Weekday mappings
  static const Map<String, int> _weekdays = {
    'monday': 1, 'mon': 1, 'm': 1,
    'tuesday': 2, 'tue': 2, 'tues': 2, 'tu': 2,
    'wednesday': 3, 'wed': 3, 'w': 3,
    'thursday': 4, 'thu': 4, 'thur': 4, 'thurs': 4, 'th': 4,
    'friday': 5, 'fri': 5, 'f': 5,
    'saturday': 6, 'sat': 6, 'sa': 6,
    'sunday': 7, 'sun': 7, 'su': 7,
  };

  // Pre-compiled patterns
  static final _simpleRecurringPattern = RegExp(
    r'-(daily|weekly|monthly|yearly)',
    caseSensitive: false,
  );
  static final _everyDayPattern = RegExp(
    r'-every[-\s]?(day|week|month|year)',
    caseSensitive: false,
  );
  static final _everyWeekdayPattern = RegExp(
    r'-every[-\s]?(mon|tue|wed|thu|fri|sat|sun)\w*',
    caseSensitive: false,
  );
  static final _repeatWeekdaysPattern = RegExp(
    r'-(repeat|every)[-\s]?(weekday|workday)s?',
    caseSensitive: false,
  );
  static final _monthlyDayPattern = RegExp(
    r'-every[-\s]?(\d{1,2})(?:st|nd|rd|th)?',
    caseSensitive: false,
  );
  static final _intervalPattern = RegExp(
    r'-every[-\s]?(\d+)[-\s]?(day|week|month|year)s?',
    caseSensitive: false,
  );

  /// Parse text for recurring patterns
  RecurringParseResult parse(String text) {
    final lower = text.toLowerCase();

    // 1. Simple recurring (-daily, -weekly)
    final simpleResult = _parseSimpleRecurring(lower);
    if (simpleResult.isRecurring) return simpleResult;

    // 2. Every-X pattern (-every-day, -every-week)
    final everyResult = _parseEveryPattern(lower);
    if (everyResult.isRecurring) return everyResult;

    // 3. Every weekday pattern (-every-monday)
    final everyWeekdayResult = _parseEveryWeekday(lower);
    if (everyWeekdayResult.isRecurring) return everyWeekdayResult;

    // 4. Compound weekdays (-mon-wed-fri)
    final compoundResult = _parseCompoundWeekdays(text);
    if (compoundResult.isRecurring) return compoundResult;

    // 5. Repeat weekdays (-repeat-weekdays)
    final repeatResult = _parseRepeatWeekdays(lower);
    if (repeatResult.isRecurring) return repeatResult;

    // 6. Interval pattern (-every-2-weeks) - check before monthly to avoid "2" matching
    final intervalResult = _parseInterval(lower);
    if (intervalResult.isRecurring) return intervalResult;

    // 7. Monthly day pattern (-every-15th)
    final monthlyResult = _parseMonthlyDay(lower);
    if (monthlyResult.isRecurring) return monthlyResult;

    return RecurringParseResult.none();
  }

  /// Parse multiple tokens that might form a weekday pattern
  RecurringParseResult parseMultipleTokens(List<String> tokens) {
    final weekdays = <int>[];
    String matchedText = '';

    for (final token in tokens) {
      final lower = token.toLowerCase().replaceAll('-', '');
      for (final entry in _weekdays.entries) {
        // Safe comparison - check full key or first 3 chars only if key is long enough
        final keyMatches = lower == entry.key ||
            (entry.key.length >= 3 && lower == entry.key.substring(0, 3));
        if (keyMatches) {
          if (!weekdays.contains(entry.value)) {
            weekdays.add(entry.value);
            matchedText += '$token ';
          }
        }
      }
    }

    if (weekdays.length > 1) {
      weekdays.sort();
      return RecurringParseResult(
        frequency: RecurrenceFrequency.weekly,
        weekdays: weekdays,
        confidence: 0.85,
        matchedText: matchedText.trim(),
      );
    }

    return RecurringParseResult.none();
  }

  RecurringParseResult _parseSimpleRecurring(String text) {
    final match = _simpleRecurringPattern.firstMatch(text);
    if (match == null) return RecurringParseResult.none();

    final frequency = switch (match.group(1)!.toLowerCase()) {
      'daily' => RecurrenceFrequency.daily,
      'weekly' => RecurrenceFrequency.weekly,
      'monthly' => RecurrenceFrequency.monthly,
      'yearly' => RecurrenceFrequency.yearly,
      _ => RecurrenceFrequency.custom,
    };

    return RecurringParseResult(
      frequency: frequency,
      confidence: 1.0,
      matchedText: match.group(0)!,
    );
  }

  RecurringParseResult _parseEveryPattern(String text) {
    final match = _everyDayPattern.firstMatch(text);
    if (match == null) return RecurringParseResult.none();

    final frequency = switch (match.group(1)!.toLowerCase()) {
      'day' => RecurrenceFrequency.daily,
      'week' => RecurrenceFrequency.weekly,
      'month' => RecurrenceFrequency.monthly,
      'year' => RecurrenceFrequency.yearly,
      _ => RecurrenceFrequency.custom,
    };

    return RecurringParseResult(
      frequency: frequency,
      confidence: 0.95,
      matchedText: match.group(0)!,
    );
  }

  RecurringParseResult _parseEveryWeekday(String text) {
    final match = _everyWeekdayPattern.firstMatch(text);
    if (match == null) return RecurringParseResult.none();

    final dayStr = match.group(1)!.toLowerCase();
    final weekday = _weekdays[dayStr] ?? _weekdays['${dayStr}day']!;

    return RecurringParseResult(
      frequency: RecurrenceFrequency.weekly,
      weekdays: [weekday],
      confidence: 0.95,
      matchedText: match.group(0)!,
    );
  }

  RecurringParseResult _parseCompoundWeekdays(String text) {
    // Find all weekday mentions in dash-separated format
    final weekdays = <int>[];
    final matches = RegExp(r'-(mon|tue|wed|thu|fri|sat|sun)', caseSensitive: false)
        .allMatches(text);

    for (final match in matches) {
      final dayStr = match.group(1)!.toLowerCase();
      final dayFromMatch = _weekdays[dayStr];
      if (dayFromMatch != null && !weekdays.contains(dayFromMatch)) {
        weekdays.add(dayFromMatch);
      }
    }

    if (weekdays.length > 1) {
      weekdays.sort();
      return RecurringParseResult(
        frequency: RecurrenceFrequency.weekly,
        weekdays: weekdays,
        confidence: 0.9,
        matchedText: text,
      );
    }

    return RecurringParseResult.none();
  }

  RecurringParseResult _parseRepeatWeekdays(String text) {
    final match = _repeatWeekdaysPattern.firstMatch(text);
    if (match == null) return RecurringParseResult.none();

    // Weekdays or workdays = Mon-Fri
    return RecurringParseResult(
      frequency: RecurrenceFrequency.weekly,
      weekdays: [1, 2, 3, 4, 5], // Mon-Fri
      confidence: 0.95,
      matchedText: match.group(0)!,
    );
  }

  RecurringParseResult _parseMonthlyDay(String text) {
    final match = _monthlyDayPattern.firstMatch(text);
    if (match == null) return RecurringParseResult.none();

    final day = int.parse(match.group(1)!);
    if (day < 1 || day > 31) return RecurringParseResult.none();

    return RecurringParseResult(
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: day,
      confidence: 0.95,
      matchedText: match.group(0)!,
    );
  }

  RecurringParseResult _parseInterval(String text) {
    final match = _intervalPattern.firstMatch(text);
    if (match == null) return RecurringParseResult.none();

    final interval = int.parse(match.group(1)!);
    final frequency = switch (match.group(2)!.toLowerCase()) {
      'day' || 'days' => RecurrenceFrequency.daily,
      'week' || 'weeks' => RecurrenceFrequency.weekly,
      'month' || 'months' => RecurrenceFrequency.monthly,
      'year' || 'years' => RecurrenceFrequency.yearly,
      _ => RecurrenceFrequency.custom,
    };

    return RecurringParseResult(
      frequency: frequency,
      interval: interval,
      confidence: 0.9,
      matchedText: match.group(0)!,
    );
  }
}
