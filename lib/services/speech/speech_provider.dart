/// Speech Provider for Riverpod state management
///
/// Provides reactive state management for speech-to-text functionality
/// with full integration into the Quick Add feature.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'speech_models.dart';
import 'speech_service.dart';

/// State for the speech provider
@immutable
class SpeechProviderState {
  /// Current state of speech recognition
  final SpeechState state;

  /// Current or last result
  final SpeechResult? result;

  /// Current error (if any)
  final SpeechError? error;

  /// Current audio level (0.0 to 1.0)
  final double audioLevel;

  /// Current configuration
  final SpeechConfig config;

  /// Recording duration so far
  final Duration recordingDuration;

  /// Whether service is available
  final bool isAvailable;

  /// Whether microphone permission is granted
  final bool hasPermission;

  const SpeechProviderState({
    this.state = SpeechState.idle,
    this.result,
    this.error,
    this.audioLevel = 0,
    this.config = SpeechConfig.defaults,
    this.recordingDuration = Duration.zero,
    this.isAvailable = true,
    this.hasPermission = false,
  });

  /// Whether currently listening
  bool get isListening => state == SpeechState.listening;

  /// Whether processing
  bool get isProcessing => state == SpeechState.processing;

  /// Whether there's an error
  bool get hasError => state == SpeechState.error && error != null;

  /// Whether we have a result
  bool get hasResult => state == SpeechState.success && result != null;

  /// Whether ready to start listening
  bool get canStart =>
      state == SpeechState.idle ||
      state == SpeechState.success ||
      state == SpeechState.error;

  /// User-friendly status message
  String get statusMessage {
    return switch (state) {
      SpeechState.idle => 'Tap to speak',
      SpeechState.requestingPermission => 'Requesting permission...',
      SpeechState.listening => 'Listening...',
      SpeechState.processing => 'Processing...',
      SpeechState.success => result?.transcription ?? 'Done!',
      SpeechState.error => error?.message ?? 'Error occurred',
      SpeechState.unavailable => 'Voice input not available',
    };
  }

  SpeechProviderState copyWith({
    SpeechState? state,
    SpeechResult? result,
    SpeechError? error,
    double? audioLevel,
    SpeechConfig? config,
    Duration? recordingDuration,
    bool? isAvailable,
    bool? hasPermission,
  }) {
    return SpeechProviderState(
      state: state ?? this.state,
      result: result ?? this.result,
      error: error ?? this.error,
      audioLevel: audioLevel ?? this.audioLevel,
      config: config ?? this.config,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      isAvailable: isAvailable ?? this.isAvailable,
      hasPermission: hasPermission ?? this.hasPermission,
    );
  }

  /// Clear error state
  SpeechProviderState clearError() {
    return copyWith(
      state: SpeechState.idle,
      error: null,
    );
  }

  /// Reset to idle
  SpeechProviderState reset() {
    return SpeechProviderState(
      config: config,
      isAvailable: isAvailable,
      hasPermission: hasPermission,
    );
  }
}

/// Provider/Notifier for speech state management
///
/// Usage with Riverpod:
/// ```dart
/// final speechProvider = StateNotifierProvider<SpeechNotifier, SpeechProviderState>((ref) {
///   return SpeechNotifier();
/// });
/// ```
class SpeechNotifier extends ChangeNotifier {
  final SpeechService _service;

  SpeechProviderState _state = const SpeechProviderState();
  SpeechProviderState get state => _state;

  StreamSubscription<SpeechState>? _stateSubscription;
  StreamSubscription<SpeechResult>? _resultSubscription;
  StreamSubscription<SpeechError>? _errorSubscription;
  StreamSubscription<AudioLevel>? _audioLevelSubscription;
  Timer? _durationTimer;

  SpeechNotifier({SpeechService? service})
      : _service = service ?? createSpeechService() {
    _init();
  }

  Future<void> _init() async {
    // Subscribe to service streams
    _stateSubscription = _service.stateStream.listen(_onStateChange);
    _resultSubscription = _service.resultStream.listen(_onResult);
    _errorSubscription = _service.errorStream.listen(_onError);
    _audioLevelSubscription = _service.audioLevelStream.listen(_onAudioLevel);

    // Check availability
    final available = await _service.isAvailable();
    final hasPermission = await _service.hasMicrophonePermission();

    _updateState(_state.copyWith(
      isAvailable: available,
      hasPermission: hasPermission,
      state: available ? SpeechState.idle : SpeechState.unavailable,
    ));
  }

  void _updateState(SpeechProviderState newState) {
    _state = newState;
    notifyListeners();
  }

  void _onStateChange(SpeechState state) {
    _updateState(_state.copyWith(state: state));

    // Start/stop duration timer based on state
    if (state == SpeechState.listening) {
      _startDurationTimer();
    } else {
      _stopDurationTimer();
    }
  }

  void _onResult(SpeechResult result) {
    _updateState(_state.copyWith(result: result));
  }

  void _onError(SpeechError error) {
    _updateState(_state.copyWith(
      state: SpeechState.error,
      error: error,
    ));
  }

  void _onAudioLevel(AudioLevel level) {
    _updateState(_state.copyWith(audioLevel: level.level));
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    final startTime = DateTime.now();
    _durationTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) {
        _updateState(_state.copyWith(
          recordingDuration: DateTime.now().difference(startTime),
        ));
      },
    );
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  /// Start listening for speech
  Future<void> startListening() async {
    if (!_state.canStart) return;

    // Clear previous result/error
    _updateState(_state.copyWith(
      result: null,
      error: null,
      recordingDuration: Duration.zero,
    ));

    await _service.startListening(config: _state.config);
  }

  /// Stop listening and get result
  Future<SpeechResult> stopListening() async {
    final result = await _service.stopListening();
    return result;
  }

  /// Cancel listening
  Future<void> cancelListening() async {
    await _service.cancelListening();
    _updateState(_state.reset());
  }

  /// Toggle listening state
  Future<void> toggleListening() async {
    if (_state.isListening) {
      await stopListening();
    } else {
      await startListening();
    }
  }

  /// Request microphone permission
  Future<bool> requestPermission() async {
    final granted = await _service.requestMicrophonePermission();
    _updateState(_state.copyWith(hasPermission: granted));
    return granted;
  }

  /// Update locale
  void setLocale(SpeechLocale locale) {
    _updateState(_state.copyWith(
      config: _state.config.copyWith(locale: locale),
    ));
  }

  /// Clear error and reset to idle
  void clearError() {
    _updateState(_state.clearError());
  }

  /// Reset to initial state
  void reset() {
    _updateState(_state.reset());
  }

  /// Retry last operation
  Future<void> retry() async {
    clearError();
    await startListening();
  }

  @override
  void dispose() {
    // CRITICAL FIX: Cancel any active listening before disposing
    // This ensures microphone is released when the provider is disposed
    if (_state.isListening || _state.isProcessing) {
      debugPrint('[SpeechNotifier] Disposing while active - canceling listening');
      // Use synchronous cancel for immediate cleanup
      _service.cancelListening();
    }
    
    _stateSubscription?.cancel();
    _resultSubscription?.cancel();
    _errorSubscription?.cancel();
    _audioLevelSubscription?.cancel();
    _durationTimer?.cancel();
    _service.dispose();
    super.dispose();
  }
}

/// Factory for creating SpeechNotifier
SpeechNotifier createSpeechNotifier() {
  return SpeechNotifier();
}
