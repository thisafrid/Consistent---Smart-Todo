/// NLP Tokenizer - Intelligent tokenization of natural language input
///
/// Handles:
/// - Smart splitting (preserves concatenated tokens like "9am")
/// - Metadata token identification
/// - Title preservation
library;

/// Token types for initial classification
enum RawTokenType {
  /// Plain word (potential title part)
  word,

  /// Tag marker (#tag)
  tag,

  /// Duration marker (~30min)
  duration,

  /// Dash-prefixed modifier (-tomorrow, -high)
  dashModifier,

  /// Time pattern (9am, 3:30pm)
  time,

  /// Number that could be date or time
  number,

  /// Special punctuation (!!, !!!)
  punctuation,

  /// Mention (@person)
  mention,
}

/// A raw token before semantic analysis
class RawToken {
  final String text;
  final RawTokenType type;
  final int startIndex;
  final int endIndex;

  const RawToken({
    required this.text,
    required this.type,
    required this.startIndex,
    required this.endIndex,
  });

  @override
  String toString() => 'RawToken($type: "$text")';
}

/// Tokenizes natural language input into raw tokens
class NLPTokenizer {
  // Pre-compiled patterns for performance
  static final _tagPattern = RegExp(r'^#\w+$');
  static final _mentionPattern = RegExp(r'^@\w+$');
  static final _durationPattern = RegExp(r'^~\d+[mh]', caseSensitive: false);
  static final _timePattern = RegExp(
    r'^\d{1,2}(:\d{2})?(am|pm|a\.m\.|p\.m\.)?$',
    caseSensitive: false,
  );
  static final _exclamationPattern = RegExp(r'^!{1,3}$');
  static final _priorityShortPattern = RegExp(r'^p[0-3]$', caseSensitive: false);

  /// Tokenize input string into raw tokens
  List<RawToken> tokenize(String input) {
    if (input.trim().isEmpty) return [];

    final tokens = <RawToken>[];
    final normalized = _normalizeInput(input);

    // Split by whitespace while tracking positions
    int currentIndex = 0;
    final parts = normalized.split(RegExp(r'\s+'));

    for (final part in parts) {
      if (part.isEmpty) continue;

      // Find actual position in original string
      final startIndex = normalized.indexOf(part, currentIndex);
      final endIndex = startIndex + part.length;

      // Handle compound tokens (e.g., "-tomorrow" or "-9am")
      final subTokens = _splitCompoundToken(part, startIndex);
      tokens.addAll(subTokens);

      currentIndex = endIndex;
    }

    return tokens;
  }

  /// Split compound tokens like "-tomorrow" or "#work-related"
  List<RawToken> _splitCompoundToken(String text, int startIndex) {
    final tokens = <RawToken>[];

    // Check if it starts with a dash modifier
    if (text.startsWith('-') && text.length > 1) {
      // Handle "-every-monday" type patterns
      if (text.contains('-', 1)) {
        tokens.add(RawToken(
          text: text,
          type: RawTokenType.dashModifier,
          startIndex: startIndex,
          endIndex: startIndex + text.length,
        ));
      } else {
        tokens.add(RawToken(
          text: text,
          type: RawTokenType.dashModifier,
          startIndex: startIndex,
          endIndex: startIndex + text.length,
        ));
      }
      return tokens;
    }

    // Single token classification
    final type = _classifyToken(text);
    tokens.add(RawToken(
      text: text,
      type: type,
      startIndex: startIndex,
      endIndex: startIndex + text.length,
    ));

    return tokens;
  }

  /// Classify a single token
  RawTokenType _classifyToken(String text) {
    if (_tagPattern.hasMatch(text)) return RawTokenType.tag;
    if (_mentionPattern.hasMatch(text)) return RawTokenType.mention;
    if (_durationPattern.hasMatch(text)) return RawTokenType.duration;
    if (_timePattern.hasMatch(text)) return RawTokenType.time;
    if (_exclamationPattern.hasMatch(text)) return RawTokenType.punctuation;
    if (_priorityShortPattern.hasMatch(text)) return RawTokenType.dashModifier;
    if (RegExp(r'^\d+$').hasMatch(text)) return RawTokenType.number;
    return RawTokenType.word;
  }

  /// Normalize input for consistent processing
  String _normalizeInput(String input) {
    return input
        .replaceAll(RegExp(r'\s+'), ' ') // Normalize whitespace
        .trim();
  }

  /// Extract likely title words (non-metadata tokens)
  List<RawToken> extractTitleTokens(List<RawToken> tokens) {
    return tokens.where((t) => t.type == RawTokenType.word).toList();
  }

  /// Extract metadata tokens
  List<RawToken> extractMetadataTokens(List<RawToken> tokens) {
    return tokens.where((t) => t.type != RawTokenType.word).toList();
  }
}
