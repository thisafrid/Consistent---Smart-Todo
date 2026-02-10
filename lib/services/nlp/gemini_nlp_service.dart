/// Gemini AI NLP Service
///
/// Provides AI-powered natural language understanding for task parsing.
/// Uses Google Gemini to handle complex and ambiguous inputs that the
/// rule-based parser cannot handle effectively.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

/// Result from Gemini AI parsing
class GeminiParseResult {
  /// Extracted task title
  final String title;

  /// Due date in ISO format (YYYY-MM-DD)
  final String? dueDate;

  /// Due time in 24h format (HH:MM)
  final String? dueTime;

  /// Priority level: none, low, medium, high, urgent
  final String? priority;

  /// Estimated duration in minutes
  final int? durationMinutes;

  /// Extracted tags
  final List<String> tags;

  /// Recurrence pattern description
  final String? recurrence;

  /// AI confidence in the parsing (0.0 - 1.0)
  final double confidence;

  /// Raw response for debugging
  final String? rawResponse;

  const GeminiParseResult({
    required this.title,
    this.dueDate,
    this.dueTime,
    this.priority,
    this.durationMinutes,
    this.tags = const [],
    this.recurrence,
    this.confidence = 0.8,
    this.rawResponse,
  });

  /// Check if result has meaningful data
  bool get hasData =>
      title.isNotEmpty ||
      dueDate != null ||
      dueTime != null ||
      priority != null;

  /// Parse from JSON response
  factory GeminiParseResult.fromJson(Map<String, dynamic> json) {
    return GeminiParseResult(
      title: json['title'] as String? ?? '',
      dueDate: json['dueDate'] as String?,
      dueTime: json['dueTime'] as String?,
      priority: json['priority'] as String?,
      durationMinutes: json['durationMinutes'] as int?,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      recurrence: json['recurrence'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.8,
    );
  }

  @override
  String toString() =>
      'GeminiParseResult(title: $title, date: $dueDate, time: $dueTime, priority: $priority)';
}

/// Service for AI-powered NLP using Gemini
class GeminiNLPService {
  GenerativeModel? _model;
  String? _apiKey;
  bool _isInitialized = false;

  /// Simple in-memory cache for repeated queries
  final Map<String, GeminiParseResult> _cache = {};
  static const int _maxCacheSize = 50;

  /// Timeout for API calls
  static const Duration _timeout = Duration(seconds: 5);

  /// System prompt for task parsing
  static const String _systemPrompt = '''
You are a task parsing assistant. Extract structured information from natural language task descriptions.

IMPORTANT: Today's date context will be provided. Use it for relative date calculations.

Return a JSON object with these fields:
- title: The core task description (required, remove date/time/priority markers)
- dueDate: ISO date YYYY-MM-DD if mentioned (null if not)
- dueTime: 24h time HH:MM if mentioned (null if not)  
- priority: "urgent", "high", "medium", "low", or null
- durationMinutes: estimated minutes if mentioned (null if not)
- tags: array of extracted tags (without # prefix)
- recurrence: pattern like "daily", "weekly", "weekdays", "every monday", or null
- confidence: 0.0-1.0 your confidence in the parsing

Examples:
Input: "call mom end of week about birthday" (today: 2024-01-15, Monday)
Output: {"title": "call mom about birthday", "dueDate": "2024-01-19", "dueTime": null, "priority": null, "durationMinutes": null, "tags": [], "recurrence": null, "confidence": 0.85}

Input: "urgent meeting with team takes about 2 hours"
Output: {"title": "meeting with team", "dueDate": null, "dueTime": null, "priority": "urgent", "durationMinutes": 120, "tags": [], "recurrence": null, "confidence": 0.9}

Input: "daily standup every weekday at 9am"
Output: {"title": "daily standup", "dueDate": null, "dueTime": "09:00", "priority": null, "durationMinutes": null, "tags": [], "recurrence": "weekdays", "confidence": 0.95}

ONLY respond with valid JSON. No explanations.
''';

  /// Initialize with API key
  Future<void> initialize(String apiKey) async {
    if (apiKey.isEmpty) {
      _isInitialized = false;
      return;
    }

    try {
      _apiKey = apiKey;
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.1, // Low temperature for consistent parsing
          maxOutputTokens: 500,
        ),
      );
      _isInitialized = true;
      debugPrint('GeminiNLPService: Initialized successfully');
    } catch (e) {
      debugPrint('GeminiNLPService: Failed to initialize: $e');
      _isInitialized = false;
    }
  }

  /// Check if service is available
  bool get isAvailable => _isInitialized && _model != null;

  /// Get the current API key (masked for display)
  String get maskedApiKey {
    if (_apiKey == null || _apiKey!.length < 8) return '••••••••';
    return '${_apiKey!.substring(0, 4)}••••${_apiKey!.substring(_apiKey!.length - 4)}';
  }

  /// Parse input using Gemini AI
  Future<GeminiParseResult?> parseWithAI(String input) async {
    if (!isAvailable) {
      debugPrint('GeminiNLPService: Not available');
      return null;
    }

    // Check cache first
    final cacheKey = input.toLowerCase().trim();
    if (_cache.containsKey(cacheKey)) {
      debugPrint('GeminiNLPService: Cache hit');
      return _cache[cacheKey];
    }

    try {
      // Add today's date for context
      final today = DateTime.now();
      final weekday = _getWeekdayName(today.weekday);
      final dateContext =
          'Today is $weekday, ${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final prompt = '''
$dateContext

Parse this task: "$input"

Return ONLY valid JSON.
''';

      final content = [Content.text(prompt)];

      // Call Gemini with timeout
      final response = await _model!.generateContent(
        content,
        generationConfig: GenerationConfig(
          temperature: 0.1,
          maxOutputTokens: 500,
        ),
      ).timeout(_timeout);

      final text = response.text;
      if (text == null || text.isEmpty) {
        debugPrint('GeminiNLPService: Empty response');
        return null;
      }

      // Parse JSON response
      final result = _parseResponse(text, input);

      // Cache successful results
      if (result != null) {
        _addToCache(cacheKey, result);
      }

      return result;
    } on TimeoutException {
      debugPrint('GeminiNLPService: Request timed out');
      return null;
    } catch (e) {
      debugPrint('GeminiNLPService: Error parsing: $e');
      return null;
    }
  }

  /// Parse JSON response from Gemini
  GeminiParseResult? _parseResponse(String text, String originalInput) {
    try {
      // Extract JSON from response (handle markdown code blocks)
      var jsonStr = text.trim();
      if (jsonStr.startsWith('```')) {
        // Extract content between code blocks
        final lines = jsonStr.split('\n');
        final startIndex = lines.indexWhere((l) => l.startsWith('```'));
        final endIndex =
            lines.lastIndexWhere((l) => l.trim() == '```');
        if (startIndex != -1 && endIndex > startIndex) {
          jsonStr = lines.sublist(startIndex + 1, endIndex).join('\n');
        }
      }

      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
      final result = GeminiParseResult.fromJson(json);

      // Validate: title should not be empty
      if (result.title.isEmpty) {
        return GeminiParseResult(
          title: originalInput,
          rawResponse: text,
        );
      }

      return GeminiParseResult(
        title: result.title,
        dueDate: result.dueDate,
        dueTime: result.dueTime,
        priority: result.priority,
        durationMinutes: result.durationMinutes,
        tags: result.tags,
        recurrence: result.recurrence,
        confidence: result.confidence,
        rawResponse: text,
      );
    } catch (e) {
      debugPrint('GeminiNLPService: JSON parse error: $e');
      debugPrint('GeminiNLPService: Raw response: $text');
      return null;
    }
  }

  /// Add to cache with size limit
  void _addToCache(String key, GeminiParseResult result) {
    if (_cache.length >= _maxCacheSize) {
      // Remove oldest entry
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = result;
  }

  /// Clear cache
  void clearCache() {
    _cache.clear();
  }

  /// Test connection with a simple query
  Future<bool> testConnection() async {
    if (!isAvailable) return false;

    try {
      final result = await parseWithAI('test task tomorrow');
      return result != null && result.title.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    _cache.clear();
    _model = null;
    _isInitialized = false;
  }

  String _getWeekdayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[weekday - 1];
  }
}
