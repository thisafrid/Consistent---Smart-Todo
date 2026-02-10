/// String extensions for NLP parsing
extension StringExtensions on String {
  /// Capitalize first letter
  String capitalize() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  /// Capitalize first letter of each word
  String capitalizeWords() =>
      split(' ').map((word) => word.capitalize()).join(' ');

  /// Remove multiple spaces and trim
  String normalizeWhitespace() => replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Check if string contains only digits
  bool get isNumeric => RegExp(r'^\d+$').hasMatch(this);

  /// Check if string is a valid time format (e.g., "3pm", "15:00")
  bool get isTimeFormat => RegExp(
    r'^(\d{1,2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.)?$',
    caseSensitive: false,
  ).hasMatch(this);

  /// Check if string starts with a hashtag
  bool get isTag => startsWith('#') && length > 1;

  /// Check if string starts with duration marker
  bool get isDurationMarker => startsWith('~') && length > 1;

  /// Check if string is a priority marker
  bool get isPriorityMarker =>
      startsWith('-') || startsWith('!') || RegExp(r'^p[0-3]$', caseSensitive: false).hasMatch(this);

  /// Extract hashtag value (without #)
  String? get tagValue => isTag ? substring(1) : null;

  /// Calculate Levenshtein distance to another string
  int levenshteinDistance(String other) {
    if (this == other) return 0;
    if (isEmpty) return other.length;
    if (other.isEmpty) return length;

    final s1 = toLowerCase();
    final s2 = other.toLowerCase();

    List<int> previousRow = List.generate(s2.length + 1, (i) => i);
    List<int> currentRow = List.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      currentRow[0] = i + 1;

      for (int j = 0; j < s2.length; j++) {
        final insertCost = currentRow[j] + 1;
        final deleteCost = previousRow[j + 1] + 1;
        final replaceCost = previousRow[j] + (s1[i] == s2[j] ? 0 : 1);

        currentRow[j + 1] = [insertCost, deleteCost, replaceCost].reduce(
          (a, b) => a < b ? a : b,
        );
      }

      final temp = previousRow;
      previousRow = currentRow;
      currentRow = temp;
    }

    return previousRow[s2.length];
  }

  /// Check if string is similar to another (within threshold)
  bool isSimilarTo(String other, {int maxDistance = 2}) {
    return levenshteinDistance(other) <= maxDistance;
  }

  /// Find best match from a list of candidates
  String? findBestMatch(List<String> candidates, {int maxDistance = 2}) {
    String? bestMatch;
    int bestDistance = maxDistance + 1;

    for (final candidate in candidates) {
      final distance = levenshteinDistance(candidate);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestMatch = candidate;
      }
    }

    return bestDistance <= maxDistance ? bestMatch : null;
  }
}

/// DateTime extensions for parsing
extension DateTimeExtensions on DateTime {
  /// Get date only (no time component)
  DateTime get dateOnly => DateTime(year, month, day);

  /// Check if date is today
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }

  /// Check if date is tomorrow
  bool get isTomorrow {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return year == tomorrow.year &&
        month == tomorrow.month &&
        day == tomorrow.day;
  }

  /// Check if date is this week
  bool get isThisWeek {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    return isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
        isBefore(endOfWeek.add(const Duration(days: 1)));
  }

  /// Format as relative date string
  String toRelativeString() {
    final now = DateTime.now();
    final today = now.dateOnly;
    final thisDate = dateOnly;
    final diff = thisDate.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 0 && diff < 7) {
      return [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ][weekday - 1];
    }
    return '$day/$month/$year';
  }
}
