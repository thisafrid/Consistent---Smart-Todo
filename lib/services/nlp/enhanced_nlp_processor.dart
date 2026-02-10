/// Enhanced Natural Language Processor
///
/// Hybrid NLP system that combines:
/// 1. Fast rule-based parsing for simple inputs (existing NaturalLanguageProcessor)
/// 2. AI-powered parsing for complex/ambiguous inputs (GeminiNLPService)
///
/// The AI enhancement is optional and gracefully falls back to rule-based parsing.
library;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import 'gemini_nlp_service.dart';
import 'natural_language_processor.dart';
import 'nlp_confidence_calculator.dart';
import 'nlp_recurring_parser.dart';

/// Enhanced NLP Processor with optional AI support
class EnhancedNaturalLanguageProcessor {
  final NaturalLanguageProcessor _offlineProcessor;
  final GeminiNLPService _geminiService;

  /// Whether AI parsing is enabled
  bool useAIParsing;

  EnhancedNaturalLanguageProcessor({
    GeminiNLPService? geminiService,
    this.useAIParsing = false,
  })  : _offlineProcessor = NaturalLanguageProcessor(),
        _geminiService = geminiService ?? GeminiNLPService();

  /// Initialize Gemini service with API key
  Future<void> initializeAI(String apiKey) async {
    await _geminiService.initialize(apiKey);
  }

  /// Check if AI is available
  bool get isAIAvailable => _geminiService.isAvailable;

  /// Get masked API key for display
  String get maskedApiKey => _geminiService.maskedApiKey;

  /// Parse input with hybrid approach
  ///
  /// If AI is enabled and available:
  /// 1. First, try AI parsing for complex inputs
  /// 2. Merge AI results with rule-based validation
  /// 3. Fall back to rule-based if AI fails
  ///
  /// If AI is disabled:
  /// - Use fast rule-based parsing only
  Future<NLPParseResult> parseAsync(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return NLPParseResult.empty(input);
    }

    // Always get rule-based result first (fast, offline)
    final offlineResult = _offlineProcessor.parse(input);

    // If AI is disabled or unavailable, return offline result
    if (!useAIParsing || !isAIAvailable) {
      return offlineResult;
    }

    // Determine if input is complex enough to warrant AI parsing
    if (!_shouldUseAI(trimmed, offlineResult)) {
      return offlineResult;
    }

    // Try AI parsing
    try {
      final aiResult = await _geminiService.parseWithAI(trimmed);

      if (aiResult == null || !aiResult.hasData) {
        return offlineResult;
      }

      // Merge AI result with offline result
      return _mergeResults(input, offlineResult, aiResult);
    } catch (e) {
      debugPrint('EnhancedNLP: AI parsing failed, using offline: $e');
      return offlineResult;
    }
  }

  /// Synchronous parse (offline only, for compatibility)
  NLPParseResult parse(String input) {
    return _offlineProcessor.parse(input);
  }

  /// Determine if AI parsing would be beneficial
  bool _shouldUseAI(String input, NLPParseResult offlineResult) {
    // Short inputs with clear markers don't need AI
    if (input.length < 15) return false;

    // If offline parsing found everything confidently, skip AI
    if (offlineResult.confidence > 0.9 &&
        offlineResult.confidenceLevel == ConfidenceLevel.high) {
      return false;
    }

    // Use AI for inputs that might have:
    // - Natural language dates ("end of week", "next friday afternoon")
    // - Implied priority ("urgent", "asap" without markers)
    // - Natural duration ("takes about an hour")
    // - Complex recurrence ("every weekday except friday")

    final complexPatterns = [
      'end of',
      'beginning of',
      'around',
      'about',
      'takes',
      'need to',
      'should',
      'must',
      'have to',
      'important',
      'urgent',
      'asap',
      'soon',
      'quickly',
      'before',
      'after',
      'except',
      'but not',
    ];

    final lower = input.toLowerCase();
    for (final pattern in complexPatterns) {
      if (lower.contains(pattern)) return true;
    }

    // If offline result has ambiguities, try AI
    if (offlineResult.ambiguities.isNotEmpty) return true;

    // If offline result has low confidence, try AI
    if (offlineResult.confidence < 0.7) return true;

    return false;
  }

  /// Merge AI result with offline result
  NLPParseResult _mergeResults(
    String input,
    NLPParseResult offline,
    GeminiParseResult ai,
  ) {
    // Prefer AI title if it's more refined
    final title = ai.title.isNotEmpty ? ai.title : offline.title;

    // Parse AI date string
    DateTime? dueDate = offline.dueDate;
    if (ai.dueDate != null && dueDate == null) {
      try {
        dueDate = DateTime.parse(ai.dueDate!);
      } catch (_) {}
    }

    // Parse AI time string
    TimeOfDay? dueTime = offline.dueTime;
    if (ai.dueTime != null && dueTime == null) {
      try {
        final parts = ai.dueTime!.split(':');
        if (parts.length == 2) {
          dueTime = TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          );
        }
      } catch (_) {}
    }

    // Parse AI priority
    TaskPriority priority = offline.priority;
    if (ai.priority != null && priority == TaskPriority.none) {
      priority = _parsePriority(ai.priority!);
    }

    // Use AI duration if offline didn't find one
    int? duration = offline.estimatedMinutes;
    if (ai.durationMinutes != null && duration == null) {
      duration = ai.durationMinutes;
    }

    // Merge tags
    final tags = <String>{...offline.tags, ...ai.tags}.toList();

    // Parse AI recurrence
    RecurringParseResult? recurring = offline.recurring;
    if (ai.recurrence != null && recurring == null) {
      recurring = _parseRecurrence(ai.recurrence!);
    }

    return NLPParseResult(
      title: title,
      originalInput: input,
      dueDate: dueDate,
      dueTime: dueTime,
      endTime: offline.endTime,
      priority: priority,
      tags: tags,
      mentions: offline.mentions,
      estimatedMinutes: duration,
      recurring: recurring,
      confidence: (offline.confidence + ai.confidence) / 2,
      confidenceLevel: ai.confidence > 0.8
          ? ConfidenceLevel.high
          : ai.confidence > 0.5
              ? ConfidenceLevel.medium
              : ConfidenceLevel.low,
      fieldConfidences: offline.fieldConfidences,
      ambiguities: [], // AI resolved ambiguities
      requiresConfirmation: false,
      parseTime: offline.parseTime,
    );
  }

  TaskPriority _parsePriority(String priority) {
    return switch (priority.toLowerCase()) {
      'urgent' => TaskPriority.urgent,
      'high' => TaskPriority.high,
      'medium' => TaskPriority.medium,
      'low' => TaskPriority.low,
      _ => TaskPriority.none,
    };
  }

  RecurringParseResult? _parseRecurrence(String recurrence) {
    final lower = recurrence.toLowerCase();

    if (lower == 'daily') {
      return RecurringParseResult(
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        matchedText: recurrence,
        confidence: 0.9,
      );
    }

    if (lower == 'weekly') {
      return RecurringParseResult(
        frequency: RecurrenceFrequency.weekly,
        interval: 1,
        matchedText: recurrence,
        confidence: 0.9,
      );
    }

    if (lower == 'weekdays' || lower.contains('weekday')) {
      return RecurringParseResult(
        frequency: RecurrenceFrequency.weekly,
        weekdays: [1, 2, 3, 4, 5], // Mon-Fri
        interval: 1,
        matchedText: recurrence,
        confidence: 0.9,
      );
    }

    if (lower == 'monthly') {
      return RecurringParseResult(
        frequency: RecurrenceFrequency.monthly,
        interval: 1,
        matchedText: recurrence,
        confidence: 0.9,
      );
    }

    // Parse "every monday" etc
    final weekdayMatch = RegExp(r'every\s+(\w+)').firstMatch(lower);
    if (weekdayMatch != null) {
      final day = weekdayMatch.group(1)!;
      final weekday = _parseWeekday(day);
      if (weekday != null) {
        return RecurringParseResult(
          frequency: RecurrenceFrequency.weekly,
          weekdays: [weekday],
          interval: 1,
          matchedText: recurrence,
          confidence: 0.85,
        );
      }
    }

    return null;
  }

  int? _parseWeekday(String day) {
    return switch (day.toLowerCase()) {
      'monday' || 'mon' => 1,
      'tuesday' || 'tue' || 'tues' => 2,
      'wednesday' || 'wed' => 3,
      'thursday' || 'thu' || 'thur' || 'thurs' => 4,
      'friday' || 'fri' => 5,
      'saturday' || 'sat' => 6,
      'sunday' || 'sun' => 7,
      _ => null,
    };
  }

  /// Test AI connection
  Future<bool> testAIConnection() async {
    return await _geminiService.testConnection();
  }

  /// Clear AI cache
  void clearCache() {
    _geminiService.clearCache();
  }

  /// Dispose resources
  void dispose() {
    _geminiService.dispose();
  }
}
