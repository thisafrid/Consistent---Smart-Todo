/// NLP Confidence Calculator - Calculates confidence scores for parsed results
///
/// Uses a weighted algorithm considering:
/// - Token match confidence (exact, pattern, fuzzy, inferred)
/// - Ambiguity count and severity
/// - Field completeness
/// - Consistency between fields
library;

import 'nlp_date_parser.dart';
import 'nlp_priority_parser.dart';
import 'nlp_recurring_parser.dart';
import 'nlp_time_parser.dart';

/// Overall confidence level
enum ConfidenceLevel {
  high(threshold: 0.85, label: 'High'),
  medium(threshold: 0.6, label: 'Medium'),
  low(threshold: 0.0, label: 'Low');

  final double threshold;
  final String label;
  const ConfidenceLevel({required this.threshold, required this.label});

  static ConfidenceLevel fromScore(double score) {
    if (score >= high.threshold) return high;
    if (score >= medium.threshold) return medium;
    return low;
  }
}

/// Detailed confidence scores for each field
class FieldConfidences {
  final double title;
  final double date;
  final double time;
  final double priority;
  final double tags;
  final double duration;
  final double recurring;

  const FieldConfidences({
    this.title = 0.0,
    this.date = 0.0,
    this.time = 0.0,
    this.priority = 0.0,
    this.tags = 0.0,
    this.duration = 0.0,
    this.recurring = 0.0,
  });

  double get average {
    final fields = [title, date, time, priority, tags, duration, recurring];
    final nonZero = fields.where((f) => f > 0).toList();
    if (nonZero.isEmpty) return 1.0; // No fields parsed = high confidence in title only
    return nonZero.reduce((a, b) => a + b) / nonZero.length;
  }

  ConfidenceLevel get level => ConfidenceLevel.fromScore(average);
}

/// Ambiguity information
class Ambiguity {
  final String field;
  final String description;
  final List<String> suggestions;
  final double severity; // 0.0 - 1.0

  const Ambiguity({
    required this.field,
    required this.description,
    this.suggestions = const [],
    this.severity = 0.5,
  });
}

/// Complete confidence result
class ConfidenceResult {
  final double overallScore;
  final ConfidenceLevel level;
  final FieldConfidences fieldConfidences;
  final List<Ambiguity> ambiguities;
  final bool requiresConfirmation;

  const ConfidenceResult({
    required this.overallScore,
    required this.level,
    required this.fieldConfidences,
    this.ambiguities = const [],
    this.requiresConfirmation = false,
  });
}

/// Calculates confidence scores for parsed results
class NLPConfidenceCalculator {
  /// Threshold below which we should ask for user confirmation
  static const confirmationThreshold = 0.6;

  /// Calculate overall confidence from individual parse results
  ConfidenceResult calculate({
    required String title,
    required String originalInput,
    DateParseResult? dateResult,
    TimeParseResult? timeResult,
    PriorityParseResult? priorityResult,
    List<String> tags = const [],
    double? durationConfidence,
    RecurringParseResult? recurringResult,
  }) {
    final ambiguities = <Ambiguity>[];

    // Calculate title confidence
    final titleConfidence = _calculateTitleConfidence(title, originalInput, ambiguities);

    // Build field confidences
    final fieldConfidences = FieldConfidences(
      title: titleConfidence,
      date: dateResult?.confidence ?? 0.0,
      time: timeResult?.confidence ?? 0.0,
      priority: priorityResult?.confidence ?? 0.0,
      tags: tags.isNotEmpty ? 1.0 : 0.0, // Tags are always high confidence if present
      duration: durationConfidence ?? 0.0,
      recurring: recurringResult?.confidence ?? 0.0,
    );

    // Check for logical inconsistencies
    _checkConsistency(
      dateResult: dateResult,
      timeResult: timeResult,
      recurringResult: recurringResult,
      ambiguities: ambiguities,
    );

    // Calculate overall score
    final overallScore = _calculateOverallScore(fieldConfidences, ambiguities);

    return ConfidenceResult(
      overallScore: overallScore,
      level: ConfidenceLevel.fromScore(overallScore),
      fieldConfidences: fieldConfidences,
      ambiguities: ambiguities,
      requiresConfirmation: overallScore < confirmationThreshold || ambiguities.isNotEmpty,
    );
  }

  double _calculateTitleConfidence(
    String title,
    String originalInput,
    List<Ambiguity> ambiguities,
  ) {
    if (title.isEmpty) {
      ambiguities.add(const Ambiguity(
        field: 'title',
        description: 'No task title detected',
        suggestions: ['Enter what the task is about'],
        severity: 1.0,
      ));
      return 0.0;
    }

    // Check if title is too short (might be incomplete)
    if (title.length < 3) {
      ambiguities.add(Ambiguity(
        field: 'title',
        description: 'Title seems very short: "$title"',
        suggestions: ['Add more details', 'Keep as is'],
        severity: 0.3,
      ));
      return 0.7;
    }

    // Check if title looks like it might be a date/time that wasn't parsed
    if (_looksLikeDateTime(title)) {
      ambiguities.add(Ambiguity(
        field: 'title',
        description: 'Title looks like a date/time. Did you mean to set a due date?',
        suggestions: ['Set as due date', 'Keep as title'],
        severity: 0.6,
      ));
      return 0.5;
    }

    return 1.0;
  }

  bool _looksLikeDateTime(String text) {
    final lower = text.toLowerCase();
    final dateTimeWords = [
      'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday',
      'tomorrow', 'today', 'tonight',
      'morning', 'afternoon', 'evening', 'noon', 'midnight',
    ];
    return dateTimeWords.any((word) => lower == word);
  }

  void _checkConsistency({
    DateParseResult? dateResult,
    TimeParseResult? timeResult,
    RecurringParseResult? recurringResult,
    required List<Ambiguity> ambiguities,
  }) {
    // Check for time without date
    if (timeResult != null && timeResult.hasTime && 
        (dateResult == null || !dateResult.hasDate) &&
        (recurringResult == null || !recurringResult.isRecurring)) {
      ambiguities.add(const Ambiguity(
        field: 'date',
        description: 'Time specified without a date',
        suggestions: ['Assume today', 'Add a date'],
        severity: 0.3,
      ));
    }

    // Check for recurring with specific date (might be start date)
    if (recurringResult != null && recurringResult.isRecurring &&
        dateResult != null && dateResult.hasDate) {
      // This is actually fine - it's the start date for the recurrence
    }
  }

  double _calculateOverallScore(
    FieldConfidences confidences,
    List<Ambiguity> ambiguities,
  ) {
    var score = confidences.average;

    // Reduce score based on ambiguities
    for (final ambiguity in ambiguities) {
      score -= ambiguity.severity * 0.2;
    }

    return score.clamp(0.0, 1.0);
  }
}
