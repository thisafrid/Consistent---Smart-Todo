/// NLP Typo Corrector - Handles common typos and abbreviations
///
/// Uses a dictionary-based approach with Levenshtein distance fallback
/// for performance (< 5ms typical).
library;

/// Result of typo correction
class TypoCorrectionResult {
  final String original;
  final String corrected;
  final double confidence;
  final bool wasCorrected;

  const TypoCorrectionResult({
    required this.original,
    required this.corrected,
    required this.confidence,
    required this.wasCorrected,
  });

  factory TypoCorrectionResult.noChange(String text) => TypoCorrectionResult(
    original: text,
    corrected: text,
    confidence: 1.0,
    wasCorrected: false,
  );
}

/// Corrects common typos in task input
class NLPTypoCorrector {
  /// Common typos and their corrections
  static const Map<String, String> _typoMap = {
    // Tomorrow variations
    'tmrw': 'tomorrow',
    'tmr': 'tomorrow',
    'tmrrow': 'tomorrow',
    'tommorow': 'tomorrow',
    'tomorow': 'tomorrow',
    'tommorrow': 'tomorrow',
    'tomorrw': 'tomorrow',
    'tm': 'tomorrow',
    'tomo': 'tomorrow',
    'tomm': 'tomorrow',
    'kal': 'tomorrow', // Hindi

    // Today variations
    'tdy': 'today',
    'td': 'today',
    'todya': 'today',
    'aaj': 'today', // Hindi

    // Yesterday
    'yday': 'yesterday',
    'yest': 'yesterday',
    'yestrday': 'yesterday',

    // Days of week abbreviations
    'mon': 'monday',
    'tue': 'tuesday',
    'tues': 'tuesday',
    'wed': 'wednesday',
    'weds': 'wednesday',
    'wednsday': 'wednesday',
    'wensday': 'wednesday',
    'thu': 'thursday',
    'thur': 'thursday',
    'thurs': 'thursday',
    'thurday': 'thursday',
    'fri': 'friday',
    'sat': 'saturday',
    'sun': 'sunday',

    // Time abbreviations
    'mrng': 'morning',
    'morn': 'morning',
    'morng': 'morning',
    'evng': 'evening',
    'eve': 'evening',
    'eveing': 'evening',
    'aftn': 'afternoon',
    'aft': 'afternoon',
    'afternon': 'afternoon',
    'nite': 'night',
    'nyt': 'night',
    'tonite': 'tonight',
    'tonigt': 'tonight',
    'midnite': 'midnight',

    // Priority variations
    'hi': 'high',
    'hgh': 'high',
    'med': 'medium',
    'lo': 'low',
    'urgt': 'urgent',
    'urgnt': 'urgent',
    'asap': 'urgent',

    // Common task words
    'mtg': 'meeting',
    'mting': 'meeting',
    'meetting': 'meeting',
    'appt': 'appointment',
    'apt': 'appointment',
    'appointmnt': 'appointment',
    'msg': 'message',
    'rmndr': 'reminder',
    'remindre': 'reminder',
    'pls': 'please',
    'plz': 'please',
    'mins': 'minutes',
    'min': 'minute',
    'hrs': 'hours',
    'hr': 'hour',

    // Recurring
    'dly': 'daily',
    'wkly': 'weekly',
    'mthly': 'monthly',
    'yrly': 'yearly',
    'evry': 'every',
    'wkday': 'weekday',
    'wkdays': 'weekdays',
    'wkend': 'weekend',
    'workday': 'weekday',
    'workdays': 'weekdays',
  };

  /// Words that should NOT be corrected (valid task words)
  static const Set<String> _preserveWords = {
    'call',
    'calls',
    'buy',
    'get',
    'send',
    'email',
    'check',
    'review',
    'fix',
    'update',
    'meeting',
    'lunch',
    'dinner',
    'breakfast',
  };

  /// Correct a single word
  TypoCorrectionResult correct(String word) {
    final lower = word.toLowerCase();

    // Don't correct preserved words
    if (_preserveWords.contains(lower)) {
      return TypoCorrectionResult.noChange(word);
    }

    // Direct lookup first (fastest)
    if (_typoMap.containsKey(lower)) {
      return TypoCorrectionResult(
        original: word,
        corrected: _typoMap[lower]!,
        confidence: 0.95,
        wasCorrected: true,
      );
    }

    // Try fuzzy matching for longer words (> 4 chars)
    if (lower.length > 4) {
      final fuzzyResult = _fuzzyMatch(lower);
      if (fuzzyResult != null) {
        return TypoCorrectionResult(
          original: word,
          corrected: fuzzyResult.corrected,
          confidence: fuzzyResult.confidence,
          wasCorrected: true,
        );
      }
    }

    return TypoCorrectionResult.noChange(word);
  }

  /// Correct text from a dash modifier (-tommorow -> -tomorrow)
  TypoCorrectionResult correctDashModifier(String text) {
    if (!text.startsWith('-') || text.length <= 1) {
      return TypoCorrectionResult.noChange(text);
    }

    final word = text.substring(1);
    final result = correct(word);

    if (result.wasCorrected) {
      return TypoCorrectionResult(
        original: text,
        corrected: '-${result.corrected}',
        confidence: result.confidence,
        wasCorrected: true,
      );
    }

    return TypoCorrectionResult.noChange(text);
  }

  /// Fuzzy match using Levenshtein distance
  _FuzzyMatchResult? _fuzzyMatch(String word) {
    const maxDistance = 2;
    String? bestMatch;
    int bestDistance = maxDistance + 1;

    // Check against common target words
    const targetWords = [
      'tomorrow',
      'today',
      'yesterday',
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
      'morning',
      'afternoon',
      'evening',
      'meeting',
      'appointment',
      'reminder',
    ];

    for (final target in targetWords) {
      final distance = _levenshteinDistance(word, target);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestMatch = target;
      }
    }

    if (bestMatch != null && bestDistance <= maxDistance) {
      // Confidence decreases with distance
      final confidence = 1.0 - (bestDistance * 0.2);
      return _FuzzyMatchResult(bestMatch, confidence);
    }

    return null;
  }

  /// Calculate Levenshtein distance between two strings
  int _levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    List<int> previousRow = List.generate(b.length + 1, (i) => i);
    List<int> currentRow = List.filled(b.length + 1, 0);

    for (int i = 0; i < a.length; i++) {
      currentRow[0] = i + 1;

      for (int j = 0; j < b.length; j++) {
        final insertCost = currentRow[j] + 1;
        final deleteCost = previousRow[j + 1] + 1;
        final replaceCost = previousRow[j] + (a[i] == b[j] ? 0 : 1);

        currentRow[j + 1] = [insertCost, deleteCost, replaceCost]
            .reduce((min, val) => val < min ? val : min);
      }

      final temp = previousRow;
      previousRow = currentRow;
      currentRow = temp;
    }

    return previousRow[b.length];
  }
}

class _FuzzyMatchResult {
  final String corrected;
  final double confidence;

  const _FuzzyMatchResult(this.corrected, this.confidence);
}
