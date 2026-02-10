/// Production-ready Speech-to-Text Service
///
/// Cross-platform speech recognition with:
/// - Real-time audio level visualization
/// - Confidence scoring
/// - Error handling with user-friendly messages
/// - Permission management
/// - Result caching
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:permission_handler/permission_handler.dart';

import 'speech_audio_meter.dart';
import 'speech_cache.dart';
import 'speech_models.dart';

/// Main interface for speech-to-text functionality
abstract class SpeechService {
  /// Current state of the service
  SpeechState get state;

  /// Stream of state changes
  Stream<SpeechState> get stateStream;

  /// Stream of speech results (interim and final)
  Stream<SpeechResult> get resultStream;

  /// Stream of audio levels for visualization
  Stream<AudioLevel> get audioLevelStream;

  /// Stream of errors
  Stream<SpeechError> get errorStream;

  /// Current configuration
  SpeechConfig get config;

  /// Whether speech recognition is available on this device
  Future<bool> isAvailable();

  /// Initialize the service
  Future<bool> initialize();

  /// Check if microphone permission is granted
  Future<bool> hasMicrophonePermission();

  /// Request microphone permission
  Future<bool> requestMicrophonePermission();

  /// Start listening for speech
  Future<void> startListening({SpeechConfig? config});

  /// Stop listening and get final result
  Future<SpeechResult> stopListening();

  /// Cancel listening (discard any audio)
  Future<void> cancelListening();

  /// Get available locales for speech recognition
  Future<List<SpeechLocale>> getAvailableLocales();

  /// Update configuration
  void updateConfig(SpeechConfig config);

  /// Dispose resources
  void dispose();
}

/// Default implementation of SpeechService
///
/// Uses the speech_to_text package for cross-platform support.
class DefaultSpeechService implements SpeechService {
  // Real speech_to_text instance
  final stt.SpeechToText _speech = stt.SpeechToText();

  final SpeechAudioMeter _audioMeter = SpeechAudioMeter();
  final SpeechCache _cache = SpeechCache();

  SpeechState _state = SpeechState.idle;
  SpeechConfig _config = SpeechConfig.defaults;
  SpeechResult? _currentResult;
  String _currentSessionId = '';
  DateTime? _listeningStartTime;
  Timer? _silenceTimer;
  Timer? _maxDurationTimer;
  bool _isInitialized = false;

  final StreamController<SpeechState> _stateController =
      StreamController<SpeechState>.broadcast();
  final StreamController<SpeechResult> _resultController =
      StreamController<SpeechResult>.broadcast();
  final StreamController<SpeechError> _errorController =
      StreamController<SpeechError>.broadcast();

  @override
  SpeechState get state => _state;

  @override
  Stream<SpeechState> get stateStream => _stateController.stream;

  @override
  Stream<SpeechResult> get resultStream => _resultController.stream;

  @override
  Stream<AudioLevel> get audioLevelStream => _audioMeter.levelStream;

  @override
  Stream<SpeechError> get errorStream => _errorController.stream;

  @override
  SpeechConfig get config => _config;

  void _setState(SpeechState newState) {
    _state = newState;
    _stateController.add(newState);
  }

  void _emitError(SpeechError error) {
    _setState(SpeechState.error);
    _errorController.add(error);
  }

  void _emitResult(SpeechResult result) {
    _currentResult = result;
    _resultController.add(result);
  }

  @override
  Future<bool> isAvailable() async {
    // Check platform support - iOS, Android, and macOS are supported
    if (!Platform.isIOS && !Platform.isAndroid && !Platform.isMacOS) {
      return false;
    }

    // Check if speech recognition is available on this device
    try {
      return await _speech.initialize();
    } catch (e) {
      debugPrint('SpeechService availability check error: $e');
      return false;
    }
  }

  @override
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      final available = await isAvailable();
      if (!available) {
        _setState(SpeechState.unavailable);
        return false;
      }

      // Initialize speech recognition with callbacks
      _isInitialized = await _speech.initialize(
        onError: (error) => _handleSpeechError(error),
        onStatus: (status) => _handleStatusChange(status),
      );

      if (_isInitialized) {
        _setState(SpeechState.idle);
      } else {
        _setState(SpeechState.unavailable);
      }

      return _isInitialized;
    } catch (e) {
      debugPrint('SpeechService initialization error: $e');
      _emitError(SpeechError.fromType(SpeechErrorType.unknown, e.toString()));
      return false;
    }
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    debugPrint('Speech error: ${error.errorMsg}, permanent: ${error.permanent}');

    SpeechErrorType errorType;

    // Map speech_to_text errors to our error types
    switch (error.errorMsg) {
      case 'error_speech_timeout':
      case 'error_no_match':
        errorType = SpeechErrorType.noSpeechDetected;
        break;
      case 'error_audio':
        errorType = SpeechErrorType.microphoneInUse;
        break;
      case 'error_network':
      case 'error_network_timeout':
        errorType = SpeechErrorType.networkError;
        break;
      case 'error_permission':
        errorType = SpeechErrorType.microphonePermissionDenied;
        break;
      case 'error_busy':
        errorType = SpeechErrorType.microphoneInUse;
        break;
      default:
        errorType = SpeechErrorType.unknown;
    }

    _emitError(SpeechError.fromType(errorType, error.errorMsg));
    _stopTimers();
    _audioMeter.stop();
  }

  void _handleStatusChange(String status) {
    debugPrint('Speech status: $status');

    switch (status) {
      case 'listening':
        _setState(SpeechState.listening);
        break;
      case 'notListening':
        if (_state == SpeechState.listening) {
          // Auto-stopped listening, process the result
          _setState(SpeechState.processing);
        }
        break;
      case 'done':
        // Processing complete
        break;
    }
  }

  @override
  Future<bool> hasMicrophonePermission() async {
    final status = await Permission.microphone.status;
    return status.isGranted;
  }

  @override
  Future<bool> requestMicrophonePermission() async {
    _setState(SpeechState.requestingPermission);

    try {
      // Request microphone permission
      final micStatus = await Permission.microphone.request();
      if (!micStatus.isGranted) {
        _emitError(SpeechError.fromType(SpeechErrorType.microphonePermissionDenied));
        return false;
      }

      // On iOS and macOS, also request speech recognition permission
      if (Platform.isIOS || Platform.isMacOS) {
        final speechStatus = await Permission.speech.request();
        if (!speechStatus.isGranted) {
          _emitError(SpeechError.fromType(SpeechErrorType.speechPermissionDenied));
          return false;
        }
      }

      _setState(SpeechState.idle);
      return true;
    } catch (e) {
      _emitError(SpeechError.fromType(
        SpeechErrorType.microphonePermissionDenied,
        e.toString(),
      ));
      return false;
    }
  }

  @override
  Future<void> startListening({SpeechConfig? config}) async {
    if (_state == SpeechState.listening) {
      return; // Already listening
    }

    // Update config if provided
    if (config != null) {
      _config = config;
    }

    // Check permission first
    final hasPermission = await hasMicrophonePermission();
    if (!hasPermission) {
      final granted = await requestMicrophonePermission();
      if (!granted) return;
    }

    // Initialize if needed
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return;
    }

    try {
      _setState(SpeechState.listening);
      _currentSessionId = SpeechCache.generateSessionId();
      _currentResult = null;
      _listeningStartTime = DateTime.now();

      // Start audio meter
      _audioMeter.start();

      // No silence timer - let user manually stop
      // The speech recognition will handle pauses naturally

      // Set up max duration timer (5 minutes max)
      _maxDurationTimer = Timer(_config.maxDuration, () {
        stopListening();
      });

      // Start REAL speech recognition using SpeechListenOptions
      await _speech.listen(
        onResult: _handleSpeechResult,
        listenFor: _config.maxDuration,
        pauseFor: const Duration(seconds: 60), // Long pause timeout - user manually stops
        localeId: _config.locale.locale.toLanguageTag(),
        onSoundLevelChange: (level) {
          // Update audio meter with real sound levels
          _audioMeter.updateLevel(SpeechAudioMeter.dbToLevel(level));
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: _config.showPartialResults,
          cancelOnError: false, // Don't cancel on errors
          autoPunctuation: true, // Enable auto punctuation
        ),
      );
    } catch (e) {
      _stopTimers();
      _audioMeter.stop();
      _emitError(SpeechError.fromType(SpeechErrorType.unknown, e.toString()));
    }
  }

  /// Handle real speech recognition results
  void _handleSpeechResult(SpeechRecognitionResult result) {
    _resetSilenceTimer();

    final speechResult = SpeechResult(
      transcription: result.recognizedWords,
      confidence: result.confidence > 0 ? result.confidence : 0.85,
      isFinal: result.finalResult,
      alternatives: result.alternates.map((a) => a.recognizedWords).toList(),
    );

    _emitResult(speechResult);

    if (result.finalResult) {
      _setState(SpeechState.success);
      _cache.put(_currentSessionId, speechResult);
    }
  }

  @override
  Future<SpeechResult> stopListening() async {
    if (_state != SpeechState.listening && _state != SpeechState.processing) {
      return _currentResult ?? SpeechResult.empty();
    }

    _setState(SpeechState.processing);
    _stopTimers();
    _audioMeter.stop();

    try {
      // Stop real speech recognition
      await _speech.stop();

      // Calculate duration
      final duration = _listeningStartTime != null
          ? DateTime.now().difference(_listeningStartTime!)
          : Duration.zero;

      // Finalize result
      final result = (_currentResult ?? SpeechResult.empty()).copyWith(
        isFinal: true,
        duration: duration,
      );

      // Cache result
      _cache.put(_currentSessionId, result);

      // Check if we got any speech
      if (result.isEmpty) {
        _emitError(SpeechError.fromType(SpeechErrorType.noSpeechDetected));
        return result;
      }

      // Success!
      _emitResult(result);
      _setState(SpeechState.success);
      return result;
    } catch (e) {
      _emitError(SpeechError.fromType(SpeechErrorType.unknown, e.toString()));
      return SpeechResult.empty();
    }
  }

  @override
  Future<void> cancelListening() async {
    if (_state != SpeechState.listening && _state != SpeechState.processing) {
      return;
    }

    _stopTimers();
    _audioMeter.stop();

    // Cancel real speech recognition
    await _speech.cancel();

    _currentResult = null;
    _setState(SpeechState.idle);
  }

  @override
  Future<List<SpeechLocale>> getAvailableLocales() async {
    try {
      final locales = await _speech.locales();
      return locales.map((l) {
        final parts = l.localeId.split('_');
        final languageCode = parts.first;
        final countryCode = parts.length > 1 ? parts.last : null;
        return SpeechLocale(
          locale: Locale(languageCode, countryCode),
          displayName: l.name,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error getting locales: $e');
      return SpeechLocale.supported;
    }
  }

  @override
  void updateConfig(SpeechConfig config) {
    _config = config;
  }

  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(_config.silenceTimeout, () {
      if (_state == SpeechState.listening) {
        stopListening();
      }
    });
  }

  void _stopTimers() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _maxDurationTimer?.cancel();
    _maxDurationTimer = null;
  }

  @override
  void dispose() {
    // CRITICAL FIX: Cancel any active speech recognition
    // This is the final safeguard to ensure microphone is always released
    if (_state == SpeechState.listening || _state == SpeechState.processing) {
      debugPrint('[SpeechService] Disposing while active - canceling speech recognition');
      _speech.cancel(); // Synchronous cancellation
      _stopTimers();
      _audioMeter.stop();
    }
    
    _stopTimers();
    _audioMeter.dispose();
    _stateController.close();
    _resultController.close();
    _errorController.close();
    _cache.clear();
  }
}

/// Factory for creating SpeechService instances
SpeechService createSpeechService() {
  return DefaultSpeechService();
}
