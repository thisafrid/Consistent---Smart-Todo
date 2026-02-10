/// Quick Add Sheet
///
/// Main bottom sheet widget for quick task creation.
/// Integrates text input, voice input, parsing feedback, and save functionality.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/nlp/natural_language_processor.dart';
import '../../services/speech/speech_provider.dart';
import 'quick_add_input_field.dart';
import 'quick_add_toolbar.dart';
import 'metadata_chip.dart';
import 'quick_add_theme.dart';
import '../../widgets/project_selector.dart';

import '../../utils/smooth_bottom_sheet.dart';
import '../../utils/smooth_page_route.dart';
import 'google_date_picker.dart';
import '../../models/recurring_pattern.dart';
import 'quick_add_screen.dart';

enum SaveButtonState { disabled, enabled, loading, success, error }

/// State for the quick add sheet
class _QuickAddSheetState {
  final String inputText;
  final bool isVoiceMode;
  final bool isListening;
  final bool isProcessing;
  final bool isSaving;
  final QuickAddParseResult? parseResult;
  final String? errorMessage;
  final SaveButtonState saveButtonState;
  final DateTime? manualDate;
  final TimeOfDay? manualTime;
  final RecurringPattern? manualRecurrence; // New
  final String? selectedProjectId;
  final TaskPriority? manualPriority;

  const _QuickAddSheetState({
    this.inputText = '',
    this.isVoiceMode = false,
    this.isListening = false,
    this.isProcessing = false,
    this.isSaving = false,
    this.parseResult,
    this.errorMessage,
    this.saveButtonState = SaveButtonState.disabled,
    this.manualDate,
    this.manualTime,
    this.manualRecurrence,
    this.selectedProjectId,
    this.manualPriority,
  });

  _QuickAddSheetState copyWith({
    String? inputText,
    bool? isVoiceMode,
    bool? isListening,
    bool? isProcessing,
    bool? isSaving,
    QuickAddParseResult? parseResult,
    String? errorMessage,
    SaveButtonState? saveButtonState,
    DateTime? manualDate,
    bool clearManualDate = false,
    TimeOfDay? manualTime,
    bool clearManualTime = false,
    RecurringPattern? manualRecurrence,
    bool clearManualRecurrence = false,
    String? selectedProjectId,
    bool clearSelectedProject = false,
    TaskPriority? manualPriority,
    bool clearManualPriority = false,
  }) {
    return _QuickAddSheetState(
      inputText: inputText ?? this.inputText,
      isVoiceMode: isVoiceMode ?? this.isVoiceMode,
      isListening: isListening ?? this.isListening,
      isProcessing: isProcessing ?? this.isProcessing,
      isSaving: isSaving ?? this.isSaving,
      parseResult: parseResult ?? this.parseResult,
      errorMessage: errorMessage,
      saveButtonState: saveButtonState ?? this.saveButtonState,
      manualDate: clearManualDate ? null : (manualDate ?? this.manualDate),
      manualTime: clearManualTime ? null : (manualTime ?? this.manualTime),
      manualRecurrence: clearManualRecurrence ? null : (manualRecurrence ?? this.manualRecurrence),
      selectedProjectId: clearSelectedProject ? null : (selectedProjectId ?? this.selectedProjectId),
      manualPriority: clearManualPriority ? null : (manualPriority ?? this.manualPriority),
    );
  }
}

/// Main quick add bottom sheet
class QuickAddSheet extends StatefulWidget {
  /// Callback when task is saved
  final Function(Task)? onTaskSaved;

  /// Callback when sheet is dismissed
  final VoidCallback? onDismissed;

  const QuickAddSheet({
    super.key,
    this.onTaskSaved,
    this.onDismissed,
  });

  /// Show the quick add screen (full-screen)
  static Future<Task?> show(BuildContext context, {DateTime? initialDate, TimeOfDay? initialTime}) {
    return Navigator.push<Task>(
      context,
      SlideUpPageRoute(page: QuickAddScreen(
        initialDate: initialDate,
        initialTime: initialTime,
      )),
    );
  }

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetStateWidget();
}

class _QuickAddSheetStateWidget extends State<QuickAddSheet> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  late final NaturalLanguageProcessor _nlpProcessor;
  late final SpeechNotifier _speechNotifier;

  _QuickAddSheetState _state = const _QuickAddSheetState();
  Timer? _debounceTimer;
  bool _hasUnsavedChanges = false;
  bool _isContentVisible = false;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _nlpProcessor = NaturalLanguageProcessor();
    _speechNotifier = SpeechNotifier();
    _setupListeners();
  }

  void _setupListeners() {
    _inputFocusNode.addListener(() {
      setState(() {});
    });

    _speechNotifier.addListener(_onSpeechStateChanged);
  }

  void _onSpeechStateChanged() {
    final speechState = _speechNotifier.state;

    if (speechState.hasResult && speechState.result!.transcription.isNotEmpty) {
      // Got speech result - update text input
      _textController.text = speechState.result!.transcription;
      _onTextChanged(speechState.result!.transcription);
    }

    setState(() {
      _state = _state.copyWith(
        isListening: speechState.isListening,
        isProcessing: speechState.isProcessing,
      );
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _textController.dispose();
    _inputFocusNode.dispose();
    _speechNotifier.removeListener(_onSpeechStateChanged);
    _speechNotifier.dispose();
    super.dispose();
  }

  void _onTextChanged(String text) {
    _hasUnsavedChanges = text.isNotEmpty;

    setState(() {
      _state = _state.copyWith(
        inputText: text,
        saveButtonState: text.isEmpty
            ? SaveButtonState.disabled
            : SaveButtonState.enabled,
      );
    });

    // Debounce parsing
    _debounceTimer?.cancel();
    if (text.isEmpty) {
      setState(() {
        _state = _state.copyWith(parseResult: null);
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _parseInput(text);
    });
  }

  Future<void> _parseInput(String text) async {
    setState(() {
      _state = _state.copyWith(isProcessing: true);
    });

    try {
      final result = await _nlpProcessor.parseAsync(text);

      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            parseResult: result,
            isProcessing: false,
            saveButtonState: result.isValid
                ? SaveButtonState.enabled
                : SaveButtonState.disabled,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            isProcessing: false,
            errorMessage: 'Failed to parse: $e',
          );
        });
      }
    }
  }

  Future<void> _onVoiceButtonTap() async {
    if (_speechNotifier.state.isListening) {
      await _speechNotifier.stopListening();
    } else {
      // Clear text if starting fresh? No, append or replace?
      // For now, let's keep it simple.
      await _speechNotifier.startListening();
    }
  }

  Future<void> _saveTask() async {
    final parseResult = _state.parseResult;
    // Allow saving if manual input exists even if parse failed?
    // Generally parseResult should be valid if title is present.
    if (_state.inputText.isEmpty) return;
    
    // Create task even if parse result is null (basic task)
    final effectiveResult = parseResult ?? QuickAddParseResult(
        originalInput: _state.inputText, 
        extractedTitle: _state.inputText
    );


    setState(() {
      _state = _state.copyWith(
        isSaving: true,
        saveButtonState: SaveButtonState.loading,
      );
    });

    try {
      var task = effectiveResult.toTask();
      
      // Override with manual values
      if (_state.manualDate != null || _state.manualTime != null) {
        task = task.copyWith(
          dueDate: _state.manualDate ?? task.dueDate,
          dueTime: _state.manualTime ?? task.dueTime,
        );
      }
      
      if (_state.manualPriority != null) {
        task = task.copyWith(priority: _state.manualPriority);
      }
      
      if (_state.manualRecurrence != null) {
        // When creating a recurring task, we should also set seriesId (usually same as ID)
        // But Task.create handles it. Here we are using copyWith on a task? 
        // parseResult.toTask() creates a Task.
        // We should ensure seriesId is set if not already.
        // But let's just set recurringPattern. The Task implementation should handle series logic later or UI handles specific series creation?
        // For now, simply saving the pattern is enough for the requirement.
        task = task.copyWith(recurringPattern: _state.manualRecurrence);
      }
      
      if (_state.selectedProjectId != null) {
        task = task.copyWith(projectId: _state.selectedProjectId);
      }

      // Show success state and trigger animation
      setState(() {
        _state = _state.copyWith(
          isSaving: false,
          saveButtonState: SaveButtonState.success,
        );
        _isSuccess = true; // Trigger toolbar animation
      });

      // Wait for checkmark animation (500ms + buffer)
      await Future.delayed(const Duration(milliseconds: 600));

      widget.onTaskSaved?.call(task);
      // Note: Don't call Navigator.pop here - onTaskSaved callback already handles it
    } catch (e) {
      setState(() {
        _state = _state.copyWith(
          isSaving: false,
          saveButtonState: SaveButtonState.error,
          errorMessage: 'Failed to save: $e',
        );
      });
    }
  }
  
  // --- Pickers ---
  
  Future<void> _showDatePicker() async {
    final now = DateTime.now();
    final result = await GoogleDatePicker.show(
      context,
      initialDate: _state.manualDate ?? _state.parseResult?.dueDate ?? now,
      initialTime: _state.manualTime ?? _state.parseResult?.dueTime,
      initialRecurrence: _state.manualRecurrence,
    );
    
    if (result != null) {
      setState(() {
        _state = _state.copyWith(
          manualDate: result['date'] as DateTime?,
          manualTime: result['time'] as TimeOfDay?,
          manualRecurrence: result['recurrence'] as RecurringPattern?,
        );
      });
    }
  }

  void _showPriorityMenu() {
    SmoothBottomSheet.show(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: QuickAddColors.surface(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            ...TaskPriority.values.reversed.map((p) => ListTile(
              leading: Icon(Icons.flag, color: _priorityColor(p)),
              title: Text(_priorityLabel(p)),
              selected: (_state.manualPriority ?? _state.parseResult?.priority) == p,
              onTap: () {
                setState(() => _state = _state.copyWith(manualPriority: p));
                Navigator.pop(context);
              },
            )),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
  
  void _showProjectPicker() {
    SmoothBottomSheet.show(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: QuickAddColors.surface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
               const SizedBox(height: 12),
               Text('Select Project', style: QuickAddTypography.subtitle),
               const SizedBox(height: 12),
               Expanded(
                 child: ProjectSelector(
                   selectedProjectId: _state.selectedProjectId,
                   onProjectSelected: (id) {
                     setState(() => _state = _state.copyWith(selectedProjectId: id));
                     Navigator.pop(context);
                   },
                 ),
               ),
            ],
          ),
        ),
      ),
    );
  }
  
  // --- Helpers ---
  
  Color _priorityColor(TaskPriority p) {
    return switch (p) {
      TaskPriority.urgent => QuickAddColors.priorityUrgent,
      TaskPriority.high => QuickAddColors.priorityHigh,
      TaskPriority.medium => QuickAddColors.priorityMedium,
      TaskPriority.low => QuickAddColors.priorityLow,
      TaskPriority.none => QuickAddColors.priorityLow,
    };
  }

  String _priorityLabel(TaskPriority p) {
    return p.name[0].toUpperCase() + p.name.substring(1);
  }
  
  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return '${d.day}/${d.month}';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    
    // Effective values (Manual > Parsed)
    final effectiveDate = _state.manualDate ?? _state.parseResult?.dueDate;
    final effectiveTime = _state.manualTime ?? _state.parseResult?.dueTime;
    final effectivePriority = _state.manualPriority ?? _state.parseResult?.priority ?? TaskPriority.none;
    final effectiveProject = _state.selectedProjectId; // Need to map ID to name? Chips usually show ID or lookup.
    // For project name lookup, we need a provider. For now, just show "Project" icon or nothing if cannot resolve name easily without provider ref.
    // Assuming we can't easily resolve name here without Consumer widget or ref.
    // Actually, ProjectSelector works because it fetches projects.
    // MetadataChip for project might be tricky without name.
    // I'll skip Project chip for now or show generic "Project Selected".
    
    final hasPriority = effectivePriority != TaskPriority.none;
    final hasDate = effectiveDate != null;

    return Container(
      decoration: BoxDecoration(
        color: QuickAddColors.background(context),
        borderRadius: QuickAddRadius.sheetRadius,
      ),
      child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              const SizedBox(height: 16),

              // Input Field
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: QuickAddInputField(
                  controller: _textController,
                  focusNode: _inputFocusNode,
                  onChanged: _onTextChanged,
                  onSubmitted: _saveTask, // Or null?
                  hintText: 'e.g., Buy milk tomorrow !high',
                  onVoiceTap: _onVoiceButtonTap,
                  isListening: _state.isListening,
                ),
              ),
              
              const SizedBox(height: 12),
              
              // Metadata Chips
              if (hasDate || hasPriority || effectiveProject != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8, runSpacing: 8,
                    children: [
                      if (hasDate)
                        MetadataChip(
                          icon: Icons.calendar_today,
                          label: _formatDate(effectiveDate!),
                          color: QuickAddColors.info,
                          onDelete: () => setState(() => _state = _state.copyWith(clearManualDate: true)), // clears manual, but what if parsed?
                          // Ideally clearManualDate=true AND maybe we need to ignore parsed?
                          // For now, assume manual override can clear. 
                          // If parsed, onDelete logic is complex. 
                          // Creating a "MetadataChip" implies "Applied".
                        ),
                        
                      if (hasPriority)
                         MetadataChip(
                          icon: Icons.flag,
                          label: _priorityLabel(effectivePriority),
                          color: _priorityColor(effectivePriority),
                          onDelete: () => setState(() => _state = _state.copyWith(clearManualPriority: true)),
                        ),
                        
                      if (effectiveProject != null)
                         MetadataChip(
                          icon: Icons.folder,
                          label: 'Project', // Placeholder
                          color: QuickAddColors.textSecondary(context),
                          onDelete: () => setState(() => _state = _state.copyWith(clearSelectedProject: true)),
                         ),
                    ],
                  ),
                ),

              // Toolbar
              QuickAddToolbar(
                onDateTap: _showDatePicker,
                onPriorityTap: _showPriorityMenu,
                onDetailsTap: () {
                   // Placeholder for Details
                }, 
                onSendTap: _saveTask,
                canSend: _state.inputText.isNotEmpty,
                isSending: _state.isSaving,
                isSuccess: _isSuccess,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
