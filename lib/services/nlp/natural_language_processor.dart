/// Production-Ready Natural Language Processor
///
/// Main entry point for parsing natural language task input.
/// Integrates all modular parsers for a complete solution.
///
/// Features:
/// - Offline processing (no API calls)
/// - < 200ms parsing time
/// - Confidence scoring for all fields
/// - Typo correction
/// - Ambiguity detection
/// - Support for 10+ input patterns
library;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import 'nlp_confidence_calculator.dart';
import 'nlp_date_parser.dart';
import 'nlp_priority_parser.dart';
import 'nlp_recurring_parser.dart';
import 'nlp_time_parser.dart';
import 'nlp_tokenizer.dart';
import 'nlp_typo_corrector.dart';

/// Result of parsing natural language input
class NLPParseResult {
  /// Extracted task title
  final String title;

  /// Original input text
  final String originalInput;

  /// Due date (null if not specified)
  final DateTime? dueDate;

  /// Due time (null if not specified)
  final TimeOfDay? dueTime;

  /// End time for time ranges (null if not a range)
  final TimeOfDay? endTime;

  /// Priority level
  final TaskPriority priority;

  /// Tags extracted from input
  final List<String> tags;

  /// Mentions (@person) extracted
  final List<String> mentions;

  /// Estimated duration in minutes
  final int? estimatedMinutes;

  /// Recurring pattern
  final RecurringParseResult? recurring;

  /// Overall confidence score (0.0 - 1.0)
  final double confidence;

  /// Confidence level
  final ConfidenceLevel confidenceLevel;

  /// Field-level confidence scores
  final FieldConfidences fieldConfidences;

  /// Detected ambiguities
  final List<Ambiguity> ambiguities;

  /// Whether user confirmation is recommended
  final bool requiresConfirmation;

  /// Parsing time (for performance monitoring)
  final Duration parseTime;

  /// Any error message
  final String? error;

  const NLPParseResult({
    required this.title,
    required this.originalInput,
    this.dueDate,
    this.dueTime,
    this.endTime,
    this.priority = TaskPriority.none,
    this.tags = const [],
    this.mentions = const [],
    this.estimatedMinutes,
    this.recurring,
    this.confidence = 1.0,
    this.confidenceLevel = ConfidenceLevel.high,
    this.fieldConfidences = const FieldConfidences(),
    this.ambiguities = const [],
    this.requiresConfirmation = false,
    this.parseTime = Duration.zero,
    this.error,
  });

  /// Whether parsing was successful
  bool get isValid => title.isNotEmpty && error == null;

  /// Whether this has any metadata beyond title
  bool get hasMetadata =>
      dueDate != null ||
      dueTime != null ||
      priority != TaskPriority.medium ||
      tags.isNotEmpty ||
      estimatedMinutes != null ||
      recurring != null;

  /// Create empty result
  factory NLPParseResult.empty(String input) => NLPParseResult(
    title: '',
    originalInput: input,
    error: 'Please enter a task',
  );

  /// Create error result
  factory NLPParseResult.error(String input, String errorMessage) => NLPParseResult(
    title: input,
    originalInput: input,
    error: errorMessage,
  );

  /// Convert to QuickAddParseResult for compatibility
  QuickAddParseResult toQuickAddResult() {
    return QuickAddParseResult(
      originalInput: originalInput,
      extractedTitle: title,
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      tags: tags,
      estimatedDuration: estimatedMinutes != null 
          ? Duration(minutes: estimatedMinutes!) 
          : null,
      recurringPattern: recurring != null && recurring!.isRecurring
          ? RecurringPattern(
              type: _mapRecurrenceType(recurring!.frequency),
              weekdays: recurring!.weekdays.map((d) => Weekday.values[d - 1]).toList(),
              dayOfMonth: recurring!.dayOfMonth,
              interval: recurring!.interval,
              originalPhrase: recurring!.matchedText,
            )
          : null,
      confidence: confidenceLevel == ConfidenceLevel.high
          ? ParseConfidence.high
          : confidenceLevel == ConfidenceLevel.medium
              ? ParseConfidence.medium
              : ParseConfidence.low,
      ambiguities: ambiguities.map((a) => AmbiguousInput(
        text: a.field,
        reason: a.description,
        suggestions: a.suggestions,
      )).toList(),
      parseTime: parseTime,
    );
  }

  RecurrenceType _mapRecurrenceType(RecurrenceFrequency? freq) {
    return switch (freq) {
      RecurrenceFrequency.daily => RecurrenceType.daily,
      RecurrenceFrequency.weekly => RecurrenceType.weekly,
      RecurrenceFrequency.monthly => RecurrenceType.monthly,
      RecurrenceFrequency.yearly => RecurrenceType.yearly,
      _ => RecurrenceType.custom,
    };
  }
}

/// Main NLP Processor
///
/// Usage:
/// ```dart
/// final processor = NaturalLanguageProcessor();
/// final result = processor.parse('buy milk tomorrow 3pm -high #grocery');
/// print(result.title); // "buy milk"
/// print(result.dueDate); // tomorrow's date
/// print(result.dueTime); // 15:00
/// print(result.priority); // TaskPriority.high
/// print(result.tags); // ["grocery"]
/// ```
class NaturalLanguageProcessor {
  final NLPTokenizer _tokenizer;
  final NLPTypoCorrector _typoCorrector;
  final NLPDateParser _dateParser;
  final NLPTimeParser _timeParser;
  final NLPPriorityParser _priorityParser;
  final NLPRecurringParser _recurringParser;
  final NLPConfidenceCalculator _confidenceCalculator;

  NaturalLanguageProcessor()
      : _tokenizer = NLPTokenizer(),
        _typoCorrector = NLPTypoCorrector(),
        _dateParser = NLPDateParser(),
        _timeParser = NLPTimeParser(),
        _priorityParser = NLPPriorityParser(),
        _recurringParser = NLPRecurringParser(),
        _confidenceCalculator = NLPConfidenceCalculator();

  /// Parse natural language input
  ///
  /// Returns [NLPParseResult] with all extracted information.
  /// Guaranteed to complete in < 200ms.
  NLPParseResult parse(String input) {
    final stopwatch = Stopwatch()..start();

    // Handle empty input
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      stopwatch.stop();
      return NLPParseResult.empty(input);
    }

    // Tokenize
    final tokens = _tokenizer.tokenize(trimmed);

    // Extract metadata and build title
    final extractedData = _extractAllMetadata(tokens, trimmed);

    stopwatch.stop();

    // Check if only metadata was provided (no title)
    if (extractedData.title.isEmpty) {
      return NLPParseResult(
        title: '',
        originalInput: input,
        error: "What's the task?",
        parseTime: stopwatch.elapsed,
      );
    }

    // Calculate confidence
    final confidenceResult = _confidenceCalculator.calculate(
      title: extractedData.title,
      originalInput: input,
      dateResult: extractedData.dateResult,
      timeResult: extractedData.timeResult,
      priorityResult: extractedData.priorityResult,
      tags: extractedData.tags,
      durationConfidence: extractedData.durationConfidence,
      recurringResult: extractedData.recurringResult,
    );

    return NLPParseResult(
      title: extractedData.title,
      originalInput: input,
      dueDate: extractedData.dateResult?.date,
      dueTime: extractedData.timeResult != null && extractedData.timeResult!.hasTime
          ? TimeOfDay(
              hour: extractedData.timeResult!.hour!,
              minute: extractedData.timeResult!.minute!,
            )
          : null,
      endTime: extractedData.timeResult != null && extractedData.timeResult!.hasEndTime
          ? TimeOfDay(
              hour: extractedData.timeResult!.endHour!,
              minute: extractedData.timeResult!.endMinute!,
            )
          : null,
      priority: _mapPriority(extractedData.priorityResult?.priority),
      tags: extractedData.tags,
      mentions: extractedData.mentions,
      estimatedMinutes: extractedData.estimatedMinutes,
      recurring: extractedData.recurringResult,
      confidence: confidenceResult.overallScore,
      confidenceLevel: confidenceResult.level,
      fieldConfidences: confidenceResult.fieldConfidences,
      ambiguities: confidenceResult.ambiguities,
      requiresConfirmation: confidenceResult.requiresConfirmation,
      parseTime: stopwatch.elapsed,
    );
  }

  /// Parse with async interface (for compatibility)
  Future<QuickAddParseResult> parseAsync(String input) async {
    final result = parse(input);
    return result.toQuickAddResult();
  }

  _ExtractedData _extractAllMetadata(List<RawToken> tokens, String originalInput) {
    final titleParts = <String>[];
    final tags = <String>[];
    final mentions = <String>[];
    final dateTokens = <String>[];
    int? estimatedMinutes;
    double? durationConfidence;
    DateParseResult? dateResult;
    TimeParseResult? timeResult;
    PriorityParseResult? priorityResult;
    RecurringParseResult? recurringResult;

    for (final token in tokens) {
      // Apply typo correction for dash modifiers
      var text = token.text;
      if (token.type == RawTokenType.dashModifier) {
        final correction = _typoCorrector.correctDashModifier(text);
        text = correction.corrected;
      } else if (token.type == RawTokenType.word) {
        final correction = _typoCorrector.correct(text);
        if (correction.wasCorrected) {
          text = correction.corrected;
        }
      }

      switch (token.type) {
        case RawTokenType.tag:
          tags.add(text.substring(1)); // Remove #
          break;

        case RawTokenType.mention:
          mentions.add(text.substring(1)); // Remove @
          break;

        case RawTokenType.duration:
          final durationResult = _parseDuration(text);
          if (durationResult != null) {
            estimatedMinutes = durationResult;
            durationConfidence = 1.0;
          }
          break;

        case RawTokenType.dashModifier:
          // Try parsing as different types
          final cleanText = text.startsWith('-') ? text : '-$text';

          // Try priority first
          final priResult = _priorityParser.parse(cleanText);
          if (priResult.hasPriority) {
            priorityResult ??= priResult;
            break;
          }

          // Try recurring patterns first (before dates, so -every-monday etc. are caught)
          final recResult = _recurringParser.parse(cleanText);
          if (recResult.isRecurring) {
            recurringResult ??= recResult;
            break;
          }

          // Try time - handle time ranges with two separate times
          final tmResult = _timeParser.parse(cleanText);
          if (tmResult.hasTime) {
            if (timeResult == null) {
              timeResult = tmResult;
            } else if (!timeResult.isRange && tmResult.hour != timeResult.hour) {
              // Two times form a range
              timeResult = TimeParseResult(
                hour: timeResult.hour,
                minute: timeResult.minute,
                endHour: tmResult.hour,
                endMinute: tmResult.minute,
                confidence: 0.9,
                matchedText: '${timeResult.matchedText} to ${tmResult.matchedText}',
                isRange: true,
              );
            }
            break;
          }

          // Try date - check if it's a weekday for potential recurring pattern
          final dtResult = _dateParser.parse(cleanText);
          if (dtResult.hasDate) {
            // Check if this is a simple weekday (collect for potential recurring pattern)
            final isWeekday = _isWeekdayToken(cleanText);
            if (isWeekday) {
              dateTokens.add(cleanText);
            } else {
              // Non-weekday date (e.g., "tomorrow", "15 dec") - assign directly
              dateResult ??= dtResult;
            }
            break;
          }

          // Collect for potential multi-weekday patterns
          dateTokens.add(cleanText);
          break;

        case RawTokenType.time:
          final tmResult = _timeParser.parse(text);
          if (tmResult.hasTime) {
            if (timeResult == null) {
              timeResult = tmResult;
            } else if (!timeResult.isRange && tmResult.hour != timeResult.hour) {
              // Two times might form a range
              final startHour = timeResult.hour!;
              final endHour = tmResult.hour!;
              timeResult = TimeParseResult(
                hour: startHour,
                minute: timeResult.minute,
                endHour: endHour,
                endMinute: tmResult.minute,
                confidence: 0.85,
                matchedText: '${timeResult.matchedText} to ${tmResult.matchedText}',
                isRange: true,
              );
            }
          }
          break;

        case RawTokenType.word:
          // Check if word could be a date or time (after typo correction)
          final dtResult = _dateParser.parse(text);
          if (dtResult.hasDate && dtResult.confidence > 0.8) {
            dateResult ??= dtResult;
          } else {
            titleParts.add(token.text); // Use original text for title
          }
          break;

        case RawTokenType.number:
        case RawTokenType.punctuation:
          // Could be part of title or special marker
          final priResult = _priorityParser.parse(text);
          if (priResult.hasPriority) {
            priorityResult ??= priResult;
          } else {
            titleParts.add(token.text);
          }
          break;
      }
    }

    // Check for multi-weekday recurring patterns or assign single date
    if (dateTokens.isNotEmpty && dateResult == null) {
      if (dateTokens.length > 1 && recurringResult == null) {
        final multiResult = _recurringParser.parseMultipleTokens(dateTokens);
        if (multiResult.isRecurring) {
          recurringResult = multiResult;
          // Also set the first occurrence as the due date
          final firstWeekday = multiResult.weekdays.first;
          final now = DateTime.now();
          var target = now;
          do {
            target = target.add(const Duration(days: 1));
          } while (target.weekday != firstWeekday);
          dateResult = DateParseResult(
            date: target,
            confidence: 0.9,
            matchedText: 'recurring weekdays',
            isRecurring: true,
            recurringWeekdays: multiResult.weekdays,
          );
        } else {
          // Not a recurring pattern, try to parse first as date
          for (final token in dateTokens) {
            final dtResult = _dateParser.parse(token);
            if (dtResult.hasDate) {
              dateResult ??= dtResult;
              break;
            }
          }
        }
      } else {
        // Single date token - parse and assign
        for (final token in dateTokens) {
          final dtResult = _dateParser.parse(token);
          if (dtResult.hasDate) {
            dateResult = dtResult;
            break;
          }
        }
      }
    }

    // If recurring has weekdays but no explicit date, calculate first occurrence
    if (recurringResult != null && recurringResult.isWeekdayPattern && dateResult == null) {
      final firstWeekday = recurringResult.weekdays.first;
      final now = DateTime.now();
      var target = now;
      do {
        target = target.add(const Duration(days: 1));
      } while (target.weekday != firstWeekday);
      dateResult = DateParseResult(
        date: target,
        confidence: 0.9,
        matchedText: 'from recurring',
        isRecurring: true,
      );
    }

    return _ExtractedData(
      title: titleParts.join(' ').trim(),
      tags: tags,
      mentions: mentions,
      estimatedMinutes: estimatedMinutes,
      durationConfidence: durationConfidence,
      dateResult: dateResult,
      timeResult: timeResult,
      priorityResult: priorityResult,
      recurringResult: recurringResult,
    );
  }

  int? _parseDuration(String text) {
    final pattern = RegExp(r'~?(\d+)\s*(min|m|hour|h|hr)s?', caseSensitive: false);
    final match = pattern.firstMatch(text);
    if (match == null) return null;

    final value = int.parse(match.group(1)!);
    final unit = match.group(2)!.toLowerCase();

    if (unit.startsWith('h')) {
      return value * 60;
    }
    return value;
  }

  TaskPriority _mapPriority(Priority? priority) {
    return switch (priority) {
      Priority.urgent => TaskPriority.urgent,
      Priority.high => TaskPriority.high,
      Priority.medium => TaskPriority.medium,
      Priority.low => TaskPriority.low,
      _ => TaskPriority.none, // Default to none
    };
  }

  /// Check if a token represents a weekday name
  bool _isWeekdayToken(String text) {
    final lower = text.toLowerCase().replaceAll('-', '');
    const weekdays = [
      'monday', 'mon', 'tuesday', 'tue', 'tues', 'wednesday', 'wed',
      'thursday', 'thu', 'thur', 'thurs', 'friday', 'fri',
      'saturday', 'sat', 'sunday', 'sun',
    ];
    return weekdays.contains(lower);
  }
}

/// Internal class for extracted data
class _ExtractedData {
  final String title;
  final List<String> tags;
  final List<String> mentions;
  final int? estimatedMinutes;
  final double? durationConfidence;
  final DateParseResult? dateResult;
  final TimeParseResult? timeResult;
  final PriorityParseResult? priorityResult;
  final RecurringParseResult? recurringResult;

  const _ExtractedData({
    required this.title,
    required this.tags,
    required this.mentions,
    this.estimatedMinutes,
    this.durationConfidence,
    this.dateResult,
    this.timeResult,
    this.priorityResult,
    this.recurringResult,
  });
}
