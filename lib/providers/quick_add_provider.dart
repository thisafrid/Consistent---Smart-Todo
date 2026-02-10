import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/nlp/natural_language_processor.dart';
import '../services/speech/speech_models.dart';
import '../services/speech/speech_service.dart';

/// UI state for the Quick Add feature
enum QuickAddUIState {
  /// Initial state, waiting for input
  idle,

  /// User is typing
  typing,

  /// Voice input is active
  listening,

  /// Parsing input in background
  parsing,

  /// Showing preview of parsed task
  preview,

  /// Saving the task
  saving,

  /// Task saved successfully
  saved,

  /// An error occurred
  error,
}

/// State for the Quick Add feature
@immutable
class QuickAddState {
  final QuickAddUIState uiState;
  final String inputText;
  final QuickAddParseResult? parseResult;
  final bool isVoiceEnabled;
  final String? errorMessage;
  final List<String> recentTasks;
  final List<String> suggestedTags;

  const QuickAddState({
    this.uiState = QuickAddUIState.idle,
    this.inputText = '',
    this.parseResult,
    this.isVoiceEnabled = false,
    this.errorMessage,
    this.recentTasks = const [],
    this.suggestedTags = const [],
  });

  /// Whether we can save the current input
  bool get canSave =>
      parseResult != null &&
      parseResult!.isValid &&
      uiState != QuickAddUIState.saving;

  /// Whether we're in a loading state
  bool get isLoading =>
      uiState == QuickAddUIState.parsing || uiState == QuickAddUIState.saving;

  /// Whether voice input is currently active
  bool get isListening => uiState == QuickAddUIState.listening;

  QuickAddState copyWith({
    QuickAddUIState? uiState,
    String? inputText,
    QuickAddParseResult? parseResult,
    bool? isVoiceEnabled,
    String? errorMessage,
    List<String>? recentTasks,
    List<String>? suggestedTags,
  }) {
    return QuickAddState(
      uiState: uiState ?? this.uiState,
      inputText: inputText ?? this.inputText,
      parseResult: parseResult ?? this.parseResult,
      isVoiceEnabled: isVoiceEnabled ?? this.isVoiceEnabled,
      errorMessage: errorMessage ?? this.errorMessage,
      recentTasks: recentTasks ?? this.recentTasks,
      suggestedTags: suggestedTags ?? this.suggestedTags,
    );
  }

  @override
  String toString() =>
      'QuickAddState(uiState: $uiState, input: "$inputText", canSave: $canSave)';
}

/// Controller for the Quick Add feature
///
/// Manages the flow: Text Input → Parse → Preview → Save
///
/// Usage with Riverpod:
/// ```dart
/// final quickAddProvider = StateNotifierProvider<QuickAddNotifier, QuickAddState>((ref) {
///   return QuickAddNotifier(
///     nlpProcessor: ref.read(nlpProcessorProvider),
///     speechService: ref.read(speechServiceProvider),
///   );
/// });
/// ```
class QuickAddNotifier extends ChangeNotifier {
  final NaturalLanguageProcessor _nlpProcessor;
  final SpeechService _speechService;

  Timer? _debounceTimer;
  StreamSubscription<SpeechResult>? _speechSubscription;

  QuickAddState _state = const QuickAddState();

  QuickAddState get state => _state;

  /// Debounce duration for parsing (ms)
  static const _debounceDuration = Duration(milliseconds: 150);

  QuickAddNotifier({
    required NaturalLanguageProcessor nlpProcessor,
    required SpeechService speechService,
  })  : _nlpProcessor = nlpProcessor,
        _speechService = speechService {
    _initVoice();
  }

  Future<void> _initVoice() async {
    final available = await _speechService.initialize();
    _updateState(_state.copyWith(isVoiceEnabled: available));
  }

  void _updateState(QuickAddState newState) {
    _state = newState;
    notifyListeners();
  }

  /// Called when text input changes
  void onTextChanged(String text) {
    _updateState(_state.copyWith(
      inputText: text,
      uiState: text.isEmpty ? QuickAddUIState.idle : QuickAddUIState.typing,
      errorMessage: null,
    ));

    // Debounce parsing to avoid blocking UI
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      _parseInput(text);
    });
  }

  /// Parse input text
  Future<void> _parseInput(String text) async {
    if (text.isEmpty) {
      _updateState(_state.copyWith(
        parseResult: QuickAddParseResult.empty(),
        uiState: QuickAddUIState.idle,
      ));
      return;
    }

    _updateState(_state.copyWith(uiState: QuickAddUIState.parsing));

    try {
      // Use parseAsync for QuickAddParseResult compatibility
      final result = await _nlpProcessor.parseAsync(text);
      _updateState(_state.copyWith(
        parseResult: result,
        uiState: QuickAddUIState.preview,
      ));
    } catch (e) {
      _updateState(_state.copyWith(
        errorMessage: 'Parsing failed: $e',
        uiState: QuickAddUIState.error,
      ));
    }
  }

  /// Force re-parse current input
  Future<void> reParse() async {
    await _parseInput(_state.inputText);
  }

  /// Start voice input
  Future<void> startVoiceInput() async {
    if (!_state.isVoiceEnabled) {
      _updateState(_state.copyWith(
        errorMessage: 'Voice input is not available',
        uiState: QuickAddUIState.error,
      ));
      return;
    }

    _updateState(_state.copyWith(uiState: QuickAddUIState.listening));

    try {
      await _speechService.startListening();

      _speechSubscription?.cancel();
      _speechSubscription = _speechService.resultStream.listen((result) {
        _updateState(_state.copyWith(inputText: result.transcription));

        if (result.isFinal) {
          _parseInput(result.transcription);
        }
      });
    } catch (e) {
      _updateState(_state.copyWith(
        errorMessage: 'Voice input failed: $e',
        uiState: QuickAddUIState.error,
      ));
    }
  }

  /// Stop voice input
  Future<void> stopVoiceInput() async {
    await _speechService.stopListening();
    _speechSubscription?.cancel();

    if (_state.inputText.isNotEmpty) {
      await _parseInput(_state.inputText);
    } else {
      _updateState(_state.copyWith(uiState: QuickAddUIState.idle));
    }
  }

  /// Resolve an ambiguity with user's choice
  void resolveAmbiguity(AmbiguousInput ambiguity, String choice) {
    // Update input based on user's choice and re-parse
    // This would be implemented based on the specific ambiguity type
    reParse();
  }

  /// Update a specific field manually
  void updateField({
    DateTime? dueDate,
    TimeOfDay? dueTime,
    TaskPriority? priority,
    List<String>? tags,
    Duration? estimatedDuration,
    RecurringPattern? recurringPattern,
  }) {
    if (_state.parseResult == null) return;

    final updated = _state.parseResult!.copyWith(
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      tags: tags,
      estimatedDuration: estimatedDuration,
      recurringPattern: recurringPattern,
    );

    _updateState(_state.copyWith(parseResult: updated));
  }

  /// Save the task
  ///
  /// Returns the created task, or null if save failed
  Future<Task?> saveTask() async {
    final result = _state.parseResult;
    if (result == null || !result.isValid) {
      return null;
    }

    _updateState(_state.copyWith(uiState: QuickAddUIState.saving));

    try {
      final task = result.toTask();

      // TODO: Save to repository
      // await _taskRepository.save(task);

      // TODO: Store for learning
      // await _learningService.learnFromTask(task);

      _updateState(_state.copyWith(uiState: QuickAddUIState.saved));

      // Reset after a brief delay
      await Future.delayed(const Duration(milliseconds: 500));
      reset();

      return task;
    } catch (e) {
      _updateState(_state.copyWith(
        errorMessage: 'Failed to save: $e',
        uiState: QuickAddUIState.error,
      ));
      return null;
    }
  }

  /// Reset to initial state
  void reset() {
    _debounceTimer?.cancel();
    _speechSubscription?.cancel();
    _updateState(QuickAddState(isVoiceEnabled: _state.isVoiceEnabled));
  }

  /// Clear error message
  void clearError() {
    _updateState(_state.copyWith(errorMessage: null));
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _speechSubscription?.cancel();
    super.dispose();
  }
}

/// Factory for creating QuickAddNotifier with default services
QuickAddNotifier createQuickAddNotifier() {
  return QuickAddNotifier(
    nlpProcessor: NaturalLanguageProcessor(),
    speechService: DefaultSpeechService(),
  );
}
