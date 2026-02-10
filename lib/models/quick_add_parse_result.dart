import 'package:flutter/material.dart';
import 'nlp_token.dart';
import 'recurring_pattern.dart';
import 'task.dart';

/// Confidence level for overall parsing result
enum ParseConfidence {
  high, // > 90% sure (exact keyword match)
  medium, // 60-90% sure (fuzzy match)
  low, // < 60% sure (guess/ambiguous)
}

/// Represents an ambiguous part of the input that needs clarification
@immutable
class AmbiguousInput {
  final String text;
  final String reason;
  final List<String> suggestions;
  final TokenType? suggestedType;

  const AmbiguousInput({
    required this.text,
    required this.reason,
    this.suggestions = const [],
    this.suggestedType,
  });

  Map<String, dynamic> toJson() => {
    'text': text,
    'reason': reason,
    'suggestions': suggestions,
    'suggestedType': suggestedType?.index,
  };

  factory AmbiguousInput.fromJson(Map<String, dynamic> json) {
    return AmbiguousInput(
      text: json['text'] as String,
      reason: json['reason'] as String,
      suggestions: List<String>.from(json['suggestions'] as List? ?? []),
      suggestedType: json['suggestedType'] != null
          ? TokenType.values[json['suggestedType'] as int]
          : null,
    );
  }
}

/// Result of parsing natural language input for quick task creation
@immutable
class QuickAddParseResult {
  /// The original user input
  final String originalInput;

  /// Extracted task title (remaining text after parsing)
  final String extractedTitle;

  /// All tokens identified in the input
  final List<NLPToken> tokens;

  /// Extracted due date (null if not found)
  final DateTime? dueDate;

  /// Extracted due time (null if not found)
  final TimeOfDay? dueTime;

  /// Extracted priority level
  final TaskPriority priority;

  /// Extracted tags (e.g., #personal, #work)
  final List<String> tags;

  /// Estimated duration (e.g., ~30min)
  final Duration? estimatedDuration;

  /// Recurring pattern (e.g., "every Monday")
  final RecurringPattern? recurringPattern;

  /// Overall parsing confidence
  final ParseConfidence confidence;

  /// List of ambiguous parts requiring user clarification
  final List<AmbiguousInput> ambiguities;

  /// Suggestions based on user history
  final List<String> historySuggestions;

  /// Time taken to parse (for performance monitoring)
  final Duration parseTime;

  /// Whether the result is complete (no ambiguities)
  bool get isComplete => ambiguities.isEmpty;

  /// Whether we have any parsed metadata
  bool get hasMetadata =>
      dueDate != null ||
      dueTime != null ||
      priority != TaskPriority.none ||
      tags.isNotEmpty ||
      estimatedDuration != null ||
      recurringPattern != null;

  /// Whether the title is valid for creating a task
  bool get isValid => extractedTitle.trim().isNotEmpty;

  const QuickAddParseResult({
    required this.originalInput,
    required this.extractedTitle,
    this.tokens = const [],
    this.dueDate,
    this.dueTime,
    this.priority = TaskPriority.none,
    this.tags = const [],
    this.estimatedDuration,
    this.recurringPattern,
    this.confidence = ParseConfidence.high,
    this.ambiguities = const [],
    this.historySuggestions = const [],
    this.parseTime = Duration.zero,
  });

  /// Create empty result for initial state
  factory QuickAddParseResult.empty() => const QuickAddParseResult(
    originalInput: '',
    extractedTitle: '',
  );

  /// Create result representing an error
  factory QuickAddParseResult.error(String input, String errorMessage) =>
      QuickAddParseResult(
        originalInput: input,
        extractedTitle: input,
        confidence: ParseConfidence.low,
        ambiguities: [
          AmbiguousInput(text: input, reason: errorMessage, suggestions: []),
        ],
      );

  /// Create a Task from this parse result
  Task toTask() {
    return Task.create(
      title: extractedTitle,
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      tags: tags,
      estimatedDuration: estimatedDuration,
      recurringPattern: recurringPattern,
      sourceText: originalInput,
    );
  }

  QuickAddParseResult copyWith({
    String? originalInput,
    String? extractedTitle,
    List<NLPToken>? tokens,
    DateTime? dueDate,
    TimeOfDay? dueTime,
    TaskPriority? priority,
    List<String>? tags,
    Duration? estimatedDuration,
    RecurringPattern? recurringPattern,
    ParseConfidence? confidence,
    List<AmbiguousInput>? ambiguities,
    List<String>? historySuggestions,
    Duration? parseTime,
  }) {
    return QuickAddParseResult(
      originalInput: originalInput ?? this.originalInput,
      extractedTitle: extractedTitle ?? this.extractedTitle,
      tokens: tokens ?? this.tokens,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      priority: priority ?? this.priority,
      tags: tags ?? this.tags,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      recurringPattern: recurringPattern ?? this.recurringPattern,
      confidence: confidence ?? this.confidence,
      ambiguities: ambiguities ?? this.ambiguities,
      historySuggestions: historySuggestions ?? this.historySuggestions,
      parseTime: parseTime ?? this.parseTime,
    );
  }

  /// Build a preview string of what will be created
  String buildPreview() {
    final parts = <String>[extractedTitle];

    if (dueDate != null) {
      parts.add('📅 ${_formatDate(dueDate!)}');
    }
    if (dueTime != null) {
      parts.add('⏰ ${_formatTime(dueTime!)}');
    }
    if (priority != TaskPriority.none) {
      parts.add('${_priorityIcon(priority)} ${priority.name}');
    }
    if (tags.isNotEmpty) {
      parts.add('🏷️ ${tags.map((t) => '#$t').join(' ')}');
    }
    if (estimatedDuration != null) {
      parts.add('⏱️ ${_formatDuration(estimatedDuration!)}');
    }
    if (recurringPattern != null) {
      parts.add('🔁 ${recurringPattern!.toHumanReadable()}');
    }

    return parts.join(' | ');
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 0 && diff < 7) {
      return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
    }
    return '${date.day}/${date.month}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes}m';
  }

  String _priorityIcon(TaskPriority p) {
    switch (p) {
      case TaskPriority.urgent:
        return '🔴';
      case TaskPriority.high:
        return '🟠';
      case TaskPriority.medium:
        return '🟡';
      case TaskPriority.low:
        return '🟢';
      case TaskPriority.none:
        return '⚪';
    }
  }

  Map<String, dynamic> toJson() => {
    'originalInput': originalInput,
    'extractedTitle': extractedTitle,
    'tokens': tokens.map((t) => t.toJson()).toList(),
    'dueDate': dueDate?.toIso8601String(),
    'dueTime': dueTime != null ? '${dueTime!.hour}:${dueTime!.minute}' : null,
    'priority': priority.index,
    'tags': tags,
    'estimatedDuration': estimatedDuration?.inMinutes,
    'recurringPattern': recurringPattern?.toJson(),
    'confidence': confidence.index,
    'ambiguities': ambiguities.map((a) => a.toJson()).toList(),
    'historySuggestions': historySuggestions,
    'parseTime': parseTime.inMicroseconds,
  };

  factory QuickAddParseResult.fromJson(Map<String, dynamic> json) {
    final timeStr = json['dueTime'] as String?;
    TimeOfDay? dueTime;
    if (timeStr != null) {
      final parts = timeStr.split(':');
      dueTime = TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    }

    return QuickAddParseResult(
      originalInput: json['originalInput'] as String,
      extractedTitle: json['extractedTitle'] as String,
      tokens: (json['tokens'] as List?)
              ?.map((t) => NLPToken.fromJson(t as Map<String, dynamic>))
              .toList() ??
          [],
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : null,
      dueTime: dueTime,
      priority: TaskPriority.values[json['priority'] as int? ?? 0],
      tags: List<String>.from(json['tags'] as List? ?? []),
      estimatedDuration: json['estimatedDuration'] != null
          ? Duration(minutes: json['estimatedDuration'] as int)
          : null,
      recurringPattern: json['recurringPattern'] != null
          ? RecurringPattern.fromJson(
              json['recurringPattern'] as Map<String, dynamic>,
            )
          : null,
      confidence: ParseConfidence.values[json['confidence'] as int? ?? 0],
      ambiguities: (json['ambiguities'] as List?)
              ?.map((a) => AmbiguousInput.fromJson(a as Map<String, dynamic>))
              .toList() ??
          [],
      historySuggestions:
          List<String>.from(json['historySuggestions'] as List? ?? []),
      parseTime: Duration(microseconds: json['parseTime'] as int? ?? 0),
    );
  }

  @override
  String toString() =>
      'QuickAddParseResult(title: "$extractedTitle", hasMetadata: $hasMetadata)';
}
