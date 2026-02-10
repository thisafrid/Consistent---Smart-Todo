/// Speech cache for transcription results
///
/// Caches recent transcriptions to avoid re-processing
/// and enables retry functionality.
library;

import 'dart:collection';

import 'speech_models.dart';

/// Caches speech results for quick retrieval
class SpeechCache {
  final int maxEntries;
  final LinkedHashMap<String, _CacheEntry> _cache = LinkedHashMap();

  SpeechCache({this.maxEntries = 10});

  /// Get cached result by session ID
  SpeechResult? get(String sessionId) {
    final entry = _cache[sessionId];
    if (entry == null) return null;

    // Check if expired (5 minutes)
    if (DateTime.now().difference(entry.timestamp) > const Duration(minutes: 5)) {
      _cache.remove(sessionId);
      return null;
    }

    return entry.result;
  }

  /// Store result with session ID
  void put(String sessionId, SpeechResult result) {
    // Remove oldest entry if at capacity
    if (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
    }

    _cache[sessionId] = _CacheEntry(
      result: result,
      timestamp: DateTime.now(),
    );
  }

  /// Get the most recent cached result
  SpeechResult? get lastResult {
    if (_cache.isEmpty) return null;
    return _cache.values.last.result;
  }

  /// Get all cached results (most recent first)
  List<SpeechResult> get recentResults {
    return _cache.values
        .toList()
        .reversed
        .map((e) => e.result)
        .toList();
  }

  /// Clear specific entry
  void remove(String sessionId) {
    _cache.remove(sessionId);
  }

  /// Clear all cached entries
  void clear() {
    _cache.clear();
  }

  /// Number of cached entries
  int get length => _cache.length;

  /// Whether cache is empty
  bool get isEmpty => _cache.isEmpty;

  /// Generate new session ID
  static String generateSessionId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }
}

class _CacheEntry {
  final SpeechResult result;
  final DateTime timestamp;

  const _CacheEntry({
    required this.result,
    required this.timestamp,
  });
}
