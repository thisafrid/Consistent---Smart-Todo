/// NLP Priority Parser - Parses priority expressions from natural language
///
/// Supports:
/// - Explicit markers: -high, -medium, -low, -urgent
/// - Short forms: -p:high, p1, p2, p3
/// - Symbols: !!, !!!, !
/// - Keywords in text: "urgent", "asap", "important"
library;

/// Priority levels
enum Priority {
  none(0),
  low(1),
  medium(2),
  high(3),
  urgent(4);

  final int value;
  const Priority(this.value);

  static Priority fromValue(int value) {
    return Priority.values.firstWhere(
      (p) => p.value == value,
      orElse: () => Priority.none,
    );
  }
}

/// Result of priority parsing
class PriorityParseResult {
  final Priority priority;
  final double confidence;
  final String matchedText;

  const PriorityParseResult({
    required this.priority,
    required this.confidence,
    required this.matchedText,
  });

  bool get hasPriority => priority != Priority.none;

  factory PriorityParseResult.none() => const PriorityParseResult(
    priority: Priority.none,
    confidence: 0,
    matchedText: '',
  );
}

/// Parses priority expressions from text
class NLPPriorityParser {
  // Priority keyword mappings
  static const Map<String, Priority> _keywords = {
    // Urgent
    'urgent': Priority.urgent,
    'asap': Priority.urgent,
    'critical': Priority.urgent,
    'emergency': Priority.urgent,

    // High
    'high': Priority.high,
    'important': Priority.high,
    'priority': Priority.high,

    // Medium
    'medium': Priority.medium,
    'normal': Priority.medium,
    'med': Priority.medium,

    // Low
    'low': Priority.low,
    'minor': Priority.low,
    'trivial': Priority.low,
  };

  // Pre-compiled patterns
  static final _dashPriorityPattern = RegExp(
    r'-(?:p:?)?(urgent|high|medium|med|low|asap|critical|important)',
    caseSensitive: false,
  );
  static final _pNumberPattern = RegExp(r'\bp([0-3])\b', caseSensitive: false);
  static final _exclamationPattern = RegExp(r'!{1,3}');

  /// Parse a text fragment for priority information
  PriorityParseResult parse(String text) {
    final lower = text.toLowerCase().trim();

    // 1. Dash-prefixed priority (-high, -urgent)
    final dashResult = _parseDashPriority(text);
    if (dashResult.hasPriority) return dashResult;

    // 2. P-number format (p0, p1, p2, p3)
    final pNumberResult = _parsePNumber(text);
    if (pNumberResult.hasPriority) return pNumberResult;

    // 3. Exclamation marks
    final exclamationResult = _parseExclamation(text);
    if (exclamationResult.hasPriority) return exclamationResult;

    // 4. Check for priority keywords in text
    final keywordResult = _parseKeyword(lower);
    if (keywordResult.hasPriority) return keywordResult;

    return PriorityParseResult.none();
  }

  PriorityParseResult _parseDashPriority(String text) {
    final match = _dashPriorityPattern.firstMatch(text);
    if (match == null) return PriorityParseResult.none();

    final keyword = match.group(1)!.toLowerCase();
    final priority = _keywords[keyword] ?? Priority.medium;

    return PriorityParseResult(
      priority: priority,
      confidence: 1.0,
      matchedText: match.group(0)!,
    );
  }

  PriorityParseResult _parsePNumber(String text) {
    final match = _pNumberPattern.firstMatch(text);
    if (match == null) return PriorityParseResult.none();

    final number = int.parse(match.group(1)!);
    // p0 = urgent, p1 = high, p2 = medium, p3 = low
    final priority = switch (number) {
      0 => Priority.urgent,
      1 => Priority.high,
      2 => Priority.medium,
      3 => Priority.low,
      _ => Priority.medium,
    };

    return PriorityParseResult(
      priority: priority,
      confidence: 0.95,
      matchedText: match.group(0)!,
    );
  }

  PriorityParseResult _parseExclamation(String text) {
    final match = _exclamationPattern.firstMatch(text);
    if (match == null) return PriorityParseResult.none();

    final exclamations = match.group(0)!;
    final priority = switch (exclamations.length) {
      1 => Priority.medium,
      2 => Priority.high,
      _ => Priority.urgent, // 3 or more
    };

    return PriorityParseResult(
      priority: priority,
      confidence: 0.9,
      matchedText: exclamations,
    );
  }

  PriorityParseResult _parseKeyword(String text) {
    for (final entry in _keywords.entries) {
      if (text.contains(entry.key)) {
        // Lower confidence since it might be part of title
        return PriorityParseResult(
          priority: entry.value,
          confidence: 0.6,
          matchedText: entry.key,
        );
      }
    }
    return PriorityParseResult.none();
  }
}
