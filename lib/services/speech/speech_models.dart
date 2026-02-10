/// Speech-to-Text models and types
///
/// Defines all models, enums, and types for the speech service.
library;

import 'dart:ui';

/// Current state of the speech service
enum SpeechState {
  /// Ready to start listening
  idle,

  /// Requesting microphone permission
  requestingPermission,

  /// Currently listening for speech
  listening,

  /// Processing the recorded audio
  processing,

  /// Successfully transcribed
  success,

  /// An error occurred
  error,

  /// Speech service not available on this device
  unavailable,
}

/// Speech recognition error types
enum SpeechErrorType {
  /// Microphone permission was denied
  microphonePermissionDenied,

  /// Speech recognition permission was denied (iOS)
  speechPermissionDenied,

  /// Microphone is being used by another app
  microphoneInUse,

  /// Network error (for cloud-based recognition)
  networkError,

  /// No speech was detected within timeout
  noSpeechDetected,

  /// Too much background noise
  tooMuchNoise,

  /// Language is not supported
  languageNotSupported,

  /// Speech recognition timeout
  timeout,

  /// Service not available on device
  serviceUnavailable,

  /// User cancelled the operation
  cancelled,

  /// Unknown error
  unknown,
}

/// Detailed speech error with user-friendly message
class SpeechError {
  final SpeechErrorType type;
  final String message;
  final String? technicalDetails;
  final bool canRetry;

  const SpeechError({
    required this.type,
    required this.message,
    this.technicalDetails,
    this.canRetry = true,
  });

  /// Create error from type with default messages
  factory SpeechError.fromType(SpeechErrorType type, [String? details]) {
    return SpeechError(
      type: type,
      message: _getDefaultMessage(type),
      technicalDetails: details,
      canRetry: _canRetry(type),
    );
  }

  static String _getDefaultMessage(SpeechErrorType type) {
    return switch (type) {
      SpeechErrorType.microphonePermissionDenied =>
        'Microphone access is needed for voice input. Please enable it in Settings.',
      SpeechErrorType.speechPermissionDenied =>
        'Speech recognition permission is needed. Please enable it in Settings.',
      SpeechErrorType.microphoneInUse =>
        'The microphone is being used by another app. Please close it and try again.',
      SpeechErrorType.networkError =>
        'Network connection issue. Please check your internet and try again.',
      SpeechErrorType.noSpeechDetected =>
        "I didn't catch that. Tap the mic and try again.",
      SpeechErrorType.tooMuchNoise =>
        "It's too noisy here. Try moving to a quieter place.",
      SpeechErrorType.languageNotSupported =>
        'This language is not supported yet.',
      SpeechErrorType.timeout =>
        'Recording timed out. Tap the mic to try again.',
      SpeechErrorType.serviceUnavailable =>
        'Voice input is not available on this device.',
      SpeechErrorType.cancelled =>
        'Voice input was cancelled.',
      SpeechErrorType.unknown =>
        'Something went wrong. Please try again.',
    };
  }

  static bool _canRetry(SpeechErrorType type) {
    return switch (type) {
      SpeechErrorType.microphonePermissionDenied => false,
      SpeechErrorType.speechPermissionDenied => false,
      SpeechErrorType.serviceUnavailable => false,
      SpeechErrorType.cancelled => true,
      _ => true,
    };
  }

  @override
  String toString() => 'SpeechError($type: $message)';
}

/// Result of speech recognition
class SpeechResult {
  /// The transcribed text
  final String transcription;

  /// Confidence score (0.0 to 1.0)
  final double confidence;

  /// Duration of the recording
  final Duration duration;

  /// Whether this is a final result (vs interim)
  final bool isFinal;

  /// Alternative transcriptions (if available)
  final List<String> alternatives;

  /// Detected language (if available)
  final String? detectedLanguage;

  const SpeechResult({
    required this.transcription,
    this.confidence = 1.0,
    this.duration = Duration.zero,
    this.isFinal = true,
    this.alternatives = const [],
    this.detectedLanguage,
  });

  /// Whether the result requires user confirmation (low confidence)
  bool get requiresConfirmation => confidence < 0.7;

  /// Whether the result is unreliable (very low confidence)
  bool get isUnreliable => confidence < 0.5;

  /// Whether the transcription is empty
  bool get isEmpty => transcription.trim().isEmpty;

  /// User-friendly confidence description
  String get confidenceDescription {
    if (confidence >= 0.9) return 'High confidence';
    if (confidence >= 0.7) return 'Good confidence';
    if (confidence >= 0.5) return 'Low confidence - please verify';
    return 'Very low confidence - consider re-recording';
  }

  /// Create an empty result
  factory SpeechResult.empty() => const SpeechResult(
    transcription: '',
    confidence: 0,
  );

  /// Create interim result (still processing)
  factory SpeechResult.interim(String text) => SpeechResult(
    transcription: text,
    confidence: 0.5,
    isFinal: false,
  );

  SpeechResult copyWith({
    String? transcription,
    double? confidence,
    Duration? duration,
    bool? isFinal,
    List<String>? alternatives,
    String? detectedLanguage,
  }) {
    return SpeechResult(
      transcription: transcription ?? this.transcription,
      confidence: confidence ?? this.confidence,
      duration: duration ?? this.duration,
      isFinal: isFinal ?? this.isFinal,
      alternatives: alternatives ?? this.alternatives,
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
    );
  }

  @override
  String toString() =>
      'SpeechResult("$transcription", confidence: ${(confidence * 100).toStringAsFixed(0)}%)';
}

/// Supported locales for speech recognition
class SpeechLocale {
  final Locale locale;
  final String displayName;
  final bool isOfflineAvailable;

  const SpeechLocale({
    required this.locale,
    required this.displayName,
    this.isOfflineAvailable = false,
  });

  /// Common locales
  static const englishUS = SpeechLocale(
    locale: Locale('en', 'US'),
    displayName: 'English (US)',
    isOfflineAvailable: true,
  );

  static const englishGB = SpeechLocale(
    locale: Locale('en', 'GB'),
    displayName: 'English (UK)',
    isOfflineAvailable: true,
  );

  static const englishIN = SpeechLocale(
    locale: Locale('en', 'IN'),
    displayName: 'English (India)',
    isOfflineAvailable: true,
  );

  static const hindi = SpeechLocale(
    locale: Locale('hi', 'IN'),
    displayName: 'Hindi',
    isOfflineAvailable: false,
  );

  /// All supported locales
  static const List<SpeechLocale> supported = [
    englishUS,
    englishGB,
    englishIN,
    hindi,
  ];

  /// Get locale by language code
  static SpeechLocale? fromLanguageCode(String code) {
    return supported.cast<SpeechLocale?>().firstWhere(
      (l) => l?.locale.languageCode == code,
      orElse: () => null,
    );
  }

  @override
  String toString() => 'SpeechLocale($displayName)';
}

/// Configuration for speech recognition
class SpeechConfig {
  /// Locale to use for recognition
  final SpeechLocale locale;

  /// Whether to show partial results during recording
  final bool showPartialResults;

  /// Maximum recording duration before auto-stop
  final Duration maxDuration;

  /// Silence duration before auto-stop
  final Duration silenceTimeout;

  /// Minimum confidence threshold for success
  final double minConfidence;

  /// Whether to use on-device recognition when available
  final bool preferOffline;

  const SpeechConfig({
    this.locale = SpeechLocale.englishIN,
    this.showPartialResults = true,
    this.maxDuration = const Duration(minutes: 5),
    this.silenceTimeout = const Duration(seconds: 60),
    this.minConfidence = 0.3,
    this.preferOffline = false,
  });

  /// Default configuration
  static const defaults = SpeechConfig();

  SpeechConfig copyWith({
    SpeechLocale? locale,
    bool? showPartialResults,
    Duration? maxDuration,
    Duration? silenceTimeout,
    double? minConfidence,
    bool? preferOffline,
  }) {
    return SpeechConfig(
      locale: locale ?? this.locale,
      showPartialResults: showPartialResults ?? this.showPartialResults,
      maxDuration: maxDuration ?? this.maxDuration,
      silenceTimeout: silenceTimeout ?? this.silenceTimeout,
      minConfidence: minConfidence ?? this.minConfidence,
      preferOffline: preferOffline ?? this.preferOffline,
    );
  }
}

/// Audio level sample for visualization
class AudioLevel {
  final double level; // 0.0 to 1.0
  final DateTime timestamp;

  const AudioLevel({
    required this.level,
    required this.timestamp,
  });

  factory AudioLevel.now(double level) => AudioLevel(
    level: level.clamp(0.0, 1.0),
    timestamp: DateTime.now(),
  );

  /// Silent level
  static final silent = AudioLevel(level: 0, timestamp: DateTime.now());
}
