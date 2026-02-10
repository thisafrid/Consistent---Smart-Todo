import 'package:flutter/foundation.dart';

/// Types of tokens that can be extracted from natural language input
enum TokenType {
  /// Plain text that becomes part of the title
  text,

  /// Date reference: "tomorrow", "next Monday", "Dec 25"
  date,

  /// Time reference: "3pm", "15:00", "morning"
  time,

  /// Priority marker: "high", "-urgent", "!!"
  priority,

  /// Tag/label: "#work", "#personal"
  tag,

  /// Duration: "~30min", "2 hours"
  duration,

  /// Recurring pattern: "every Monday", "daily"
  recurring,

  /// Action verb that might indicate task type
  verb,

  /// Unknown/ambiguous token
  unknown,
}

/// Confidence level for token classification
enum TokenConfidence {
  /// Exact match (e.g., "#tag" prefix)
  exact,

  /// Pattern match (e.g., "3pm" matches time pattern)
  pattern,

  /// Fuzzy match (e.g., "tmrw" → tomorrow)
  fuzzy,

  /// Contextual inference (e.g., "meeting" → likely has time)
  inferred,
}

/// Represents a parsed token from natural language input
@immutable
class NLPToken {
  /// The original text of this token
  final String text;

  /// The normalized/standardized version
  final String normalizedText;

  /// Type of token identified
  final TokenType type;

  /// How confident we are in this classification
  final TokenConfidence confidence;

  /// Start position in original string
  final int startIndex;

  /// End position in original string
  final int endIndex;

  /// Parsed value (DateTime for date, TimeOfDay for time, etc.)
  final dynamic parsedValue;

  /// Optional metadata about the token
  final Map<String, dynamic>? metadata;

  const NLPToken({
    required this.text,
    required this.normalizedText,
    required this.type,
    required this.confidence,
    required this.startIndex,
    required this.endIndex,
    this.parsedValue,
    this.metadata,
  });

  /// Create a text token (default for unrecognized text)
  factory NLPToken.text(String text, int startIndex) {
    return NLPToken(
      text: text,
      normalizedText: text.toLowerCase().trim(),
      type: TokenType.text,
      confidence: TokenConfidence.exact,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
    );
  }

  /// Create a date token
  factory NLPToken.date(
    String text,
    int startIndex,
    DateTime parsedDate,
    TokenConfidence confidence,
  ) {
    return NLPToken(
      text: text,
      normalizedText: parsedDate.toIso8601String().split('T')[0],
      type: TokenType.date,
      confidence: confidence,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
      parsedValue: parsedDate,
    );
  }

  /// Create a time token
  factory NLPToken.time(
    String text,
    int startIndex,
    int hour,
    int minute,
    TokenConfidence confidence,
  ) {
    return NLPToken(
      text: text,
      normalizedText:
          '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
      type: TokenType.time,
      confidence: confidence,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
      parsedValue: {'hour': hour, 'minute': minute},
    );
  }

  /// Create a priority token
  factory NLPToken.priority(
    String text,
    int startIndex,
    int priorityLevel, // 0-4 matching TaskPriority enum
    TokenConfidence confidence,
  ) {
    return NLPToken(
      text: text,
      normalizedText: ['none', 'low', 'medium', 'high', 'urgent'][priorityLevel],
      type: TokenType.priority,
      confidence: confidence,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
      parsedValue: priorityLevel,
    );
  }

  /// Create a tag token
  factory NLPToken.tag(String text, int startIndex) {
    // Remove # prefix if present
    final tagName = text.startsWith('#') ? text.substring(1) : text;
    return NLPToken(
      text: text,
      normalizedText: tagName.toLowerCase(),
      type: TokenType.tag,
      confidence: TokenConfidence.exact,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
      parsedValue: tagName,
    );
  }

  /// Create a duration token
  factory NLPToken.duration(
    String text,
    int startIndex,
    Duration duration,
    TokenConfidence confidence,
  ) {
    return NLPToken(
      text: text,
      normalizedText: '${duration.inMinutes}min',
      type: TokenType.duration,
      confidence: confidence,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
      parsedValue: duration,
    );
  }

  /// Create a recurring pattern token
  factory NLPToken.recurring(
    String text,
    int startIndex,
    TokenConfidence confidence,
  ) {
    return NLPToken(
      text: text,
      normalizedText: text.toLowerCase(),
      type: TokenType.recurring,
      confidence: confidence,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
    );
  }

  /// Create a verb token
  factory NLPToken.verb(String text, int startIndex) {
    return NLPToken(
      text: text,
      normalizedText: text.toLowerCase(),
      type: TokenType.verb,
      confidence: TokenConfidence.inferred,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
    );
  }

  /// Whether this token is metadata (not part of title)
  bool get isMetadata => type != TokenType.text && type != TokenType.unknown;

  /// Whether this token has high confidence
  bool get isHighConfidence =>
      confidence == TokenConfidence.exact ||
      confidence == TokenConfidence.pattern;

  /// Length of the token
  int get length => endIndex - startIndex;

  NLPToken copyWith({
    String? text,
    String? normalizedText,
    TokenType? type,
    TokenConfidence? confidence,
    int? startIndex,
    int? endIndex,
    dynamic parsedValue,
    Map<String, dynamic>? metadata,
  }) {
    return NLPToken(
      text: text ?? this.text,
      normalizedText: normalizedText ?? this.normalizedText,
      type: type ?? this.type,
      confidence: confidence ?? this.confidence,
      startIndex: startIndex ?? this.startIndex,
      endIndex: endIndex ?? this.endIndex,
      parsedValue: parsedValue ?? this.parsedValue,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() => {
    'text': text,
    'normalizedText': normalizedText,
    'type': type.index,
    'confidence': confidence.index,
    'startIndex': startIndex,
    'endIndex': endIndex,
    'parsedValue': _serializeParsedValue(),
    'metadata': metadata,
  };

  dynamic _serializeParsedValue() {
    if (parsedValue == null) return null;
    if (parsedValue is DateTime) {
      return (parsedValue as DateTime).toIso8601String();
    }
    if (parsedValue is Duration) {
      return (parsedValue as Duration).inMinutes;
    }
    return parsedValue;
  }

  factory NLPToken.fromJson(Map<String, dynamic> json) {
    return NLPToken(
      text: json['text'] as String,
      normalizedText: json['normalizedText'] as String,
      type: TokenType.values[json['type'] as int],
      confidence: TokenConfidence.values[json['confidence'] as int],
      startIndex: json['startIndex'] as int,
      endIndex: json['endIndex'] as int,
      parsedValue: json['parsedValue'],
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NLPToken &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          type == other.type &&
          startIndex == other.startIndex;

  @override
  int get hashCode => Object.hash(text, type, startIndex);

  @override
  String toString() => 'NLPToken($type: "$text" → "$normalizedText")';
}
