/// Quick Add Screen
///
/// Full-screen experience for task creation with modern UX.
/// Replaces the bottom sheet for a more spacious, premium feel.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/nlp/natural_language_processor.dart';
import '../../services/speech/speech_provider.dart';
import '../../widgets/project_selector.dart';
import '../../utils/smooth_bottom_sheet.dart';

import 'quick_add_theme.dart';
import 'metadata_chip.dart';
import 'google_date_picker.dart';
import '../../utils/date_time_formatter.dart';

/// Full-screen Quick Add experience
class QuickAddScreen extends StatefulWidget {
  final DateTime? initialDate;
  final TimeOfDay? initialTime;
  
  const QuickAddScreen({
    super.key, 
    this.initialDate,
    this.initialTime,
  });

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends State<QuickAddScreen> with WidgetsBindingObserver {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  late final NaturalLanguageProcessor _nlpProcessor;
  late final SpeechNotifier _speechNotifier;

  // State
  String _inputText = '';
  bool _isListening = false;
  // NLP processing state tracked by debounce timer
  bool _isSaving = false;
  bool _isSuccess = false;
  QuickAddParseResult? _parseResult;

  // Manual overrides
  DateTime? _manualDate;
  TimeOfDay? _manualTime;
  RecurringPattern? _manualRecurrence;
  String? _selectedProjectId;
  TaskPriority? _manualPriority;

  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _nlpProcessor = NaturalLanguageProcessor();
    _speechNotifier = SpeechNotifier();
    _speechNotifier.addListener(_onSpeechStateChanged);
    
    // Pre-fill with initial date if provided (e.g., from calendar)
    if (widget.initialDate != null) {
      _manualDate = widget.initialDate;
    }
    
    // Pre-fill with initial time if provided
    if (widget.initialTime != null) {
      _manualTime = widget.initialTime;
    }
    
    // Add lifecycle observer to monitor app state
    WidgetsBinding.instance.addObserver(this);

    // Auto-focus after animation completes
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        _inputFocusNode.requestFocus();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    super.didChangeAppLifecycleState(lifecycleState);
    
    // CRITICAL: Stop microphone when app goes to background or becomes inactive
    if (lifecycleState == AppLifecycleState.paused || 
        lifecycleState == AppLifecycleState.inactive) {
      if (_speechNotifier.state.isListening) {
        debugPrint('[QuickAdd] App backgrounded while listening - stopping microphone');
        _speechNotifier.stopListening();
      }
    }
  }

  void _onSpeechStateChanged() {
    final speechState = _speechNotifier.state;

    if (speechState.hasResult && speechState.result!.transcription.isNotEmpty) {
      _textController.text = speechState.result!.transcription;
      _onTextChanged(speechState.result!.transcription);
    }

    setState(() {
      _isListening = speechState.isListening;
    });
  }

  @override
  void dispose() {
    // CRITICAL FIX: Stop microphone BEFORE disposing
    // This prevents the microphone from continuing to record after screen is closed
    if (_speechNotifier.state.isListening) {
      debugPrint('[QuickAdd] Disposing while listening - stopping microphone');
      // Use stopListening() to properly finalize the session
      _speechNotifier.stopListening();
    }
    
    // Remove lifecycle observer
    WidgetsBinding.instance.removeObserver(this);
    
    _debounceTimer?.cancel();
    _textController.dispose();
    _inputFocusNode.dispose();
    _speechNotifier.removeListener(_onSpeechStateChanged);
    _speechNotifier.dispose();
    super.dispose();
  }

  void _onTextChanged(String text) {
    setState(() {
      _inputText = text;
    });

    _debounceTimer?.cancel();
    if (text.isEmpty) {
      setState(() {
        _parseResult = null;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _parseInput(text);
    });
  }

  Future<void> _parseInput(String text) async {
    try {
      final result = await _nlpProcessor.parseAsync(text);

      if (mounted) {
        setState(() {
          _parseResult = result;
        });
      }
    } catch (e) {
      // Parsing failed, result remains null
    }
  }

  Future<void> _onVoiceButtonTap() async {
    if (_speechNotifier.state.isListening) {
      await _speechNotifier.stopListening();
    } else {
      await _speechNotifier.startListening();
    }
  }

  Future<void> _saveTask() async {
    if (_inputText.isEmpty) return;

    final effectiveResult = _parseResult ??
        QuickAddParseResult(
          originalInput: _inputText,
          extractedTitle: _inputText,
        );

    setState(() {
      _isSaving = true;
    });

    try {
      var task = effectiveResult.toTask();

      // Apply manual overrides
      if (_manualDate != null || _manualTime != null) {
        task = task.copyWith(
          dueDate: _manualDate ?? task.dueDate,
          dueTime: _manualTime ?? task.dueTime,
        );
      }

      if (_manualPriority != null) {
        task = task.copyWith(priority: _manualPriority);
      }

      if (_manualRecurrence != null) {
        task = task.copyWith(recurringPattern: _manualRecurrence);
      }

      if (_selectedProjectId != null) {
        task = task.copyWith(projectId: _selectedProjectId);
      }

      setState(() {
        _isSaving = false;
        _isSuccess = true;
      });

      // Wait for checkmark animation
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.of(context).pop(task);
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });
    }
  }

  void _close() {
    // CRITICAL: Stop microphone before closing screen
    if (_speechNotifier.state.isListening) {
      debugPrint('[QuickAdd] Closing screen while listening - stopping microphone');
      _speechNotifier.stopListening();
    }
    Navigator.of(context).pop();
  }

  // --- Pickers ---

  Future<void> _showDatePicker() async {
    final now = DateTime.now();
    final result = await GoogleDatePicker.show(
      context,
      initialDate: _manualDate ?? _parseResult?.dueDate ?? now,
      initialTime: _manualTime ?? _parseResult?.dueTime,
      initialRecurrence: _manualRecurrence,
    );

    if (result != null) {
      setState(() {
        _manualDate = result['date'] as DateTime?;
        _manualTime = result['time'] as TimeOfDay?;
        _manualRecurrence = result['recurrence'] as RecurringPattern?;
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
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ...TaskPriority.values.reversed.map(
              (p) => ListTile(
                leading: Icon(Icons.flag, color: _priorityColor(p)),
                title: Text(_priorityLabel(p)),
                selected:
                    (_manualPriority ?? _parseResult?.priority) == p,
                onTap: () {
                  setState(() => _manualPriority = p);
                  Navigator.pop(context);
                },
              ),
            ),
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
                  selectedProjectId: _selectedProjectId,
                  onProjectSelected: (id) {
                    setState(() => _selectedProjectId = id);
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



  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Effective values (Manual > Parsed)
    final effectiveDate = _manualDate ?? _parseResult?.dueDate;
    final effectiveTime = _manualTime ?? _parseResult?.dueTime;
    final effectivePriority =
        _manualPriority ?? _parseResult?.priority ?? TaskPriority.none;

    final hasPriority = effectivePriority != TaskPriority.none;
    final hasDate = effectiveDate != null;
    final hasAnyParsed = hasDate || hasPriority || _selectedProjectId != null;

    return Scaffold(
      backgroundColor: QuickAddColors.background(context),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: QuickAddColors.background(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _close,
          tooltip: 'Close',
        ),
        title: Text(
          'New Task',
          style: QuickAddTypography.title.copyWith(
            color: QuickAddColors.textPrimary(context),
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(
              _isListening ? Icons.mic : Icons.mic_none,
              color: _isListening
                  ? QuickAddColors.recording
                  : QuickAddColors.textSecondary(context),
            ),
            onPressed: _onVoiceButtonTap,
            tooltip: _isListening ? 'Stop listening' : 'Voice input',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Main content - scrollable
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // Large Title Input
                    TextField(
                      controller: _textController,
                      focusNode: _inputFocusNode,
                      onChanged: _onTextChanged,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: QuickAddColors.textPrimary(context),
                        height: 1.4,
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: null,
                      minLines: 2,
                      decoration: InputDecoration(
                        hintText: _isListening
                            ? 'Listening...'
                            : 'What needs to be done?',
                        hintStyle: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          color: _isListening
                              ? QuickAddColors.primary
                              : QuickAddColors.textSecondary(context)
                                  .withValues(alpha: 0.6),
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      cursorColor: QuickAddColors.primary,
                      cursorWidth: 2.5,
                    ),

                    const SizedBox(height: 24),

                    // Parsed Preview
                    if (hasAnyParsed) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Detected',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: QuickAddColors.textSecondary(context),
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (hasDate)
                                  MetadataChip(
                                    icon: Icons.calendar_today,
                                    label: DateTimeFormatter.formatTaskDateTime(effectiveDate, effectiveTime),
                                    color: QuickAddColors.info,
                                    onTap: _showDatePicker,
                                    onDelete: () => setState(() {
                                      _manualDate = null;
                                      _manualTime = null;
                                    }),
                                  ),
                                if (hasPriority)
                                  MetadataChip(
                                    icon: Icons.flag,
                                    label: _priorityLabel(effectivePriority),
                                    color: _priorityColor(effectivePriority),
                                    onTap: _showPriorityMenu,
                                    onDelete: () =>
                                        setState(() => _manualPriority = null),
                                  ),
                                if (_selectedProjectId != null)
                                  MetadataChip(
                                    icon: Icons.folder,
                                    label: 'Project',
                                    color: QuickAddColors.textSecondary(context),
                                    onTap: _showProjectPicker,
                                    onDelete: () =>
                                        setState(() => _selectedProjectId = null),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Quick Action Buttons
                    Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: QuickAddColors.textSecondary(context),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _ActionButton(
                          icon: Icons.calendar_today_outlined,
                          label: 'Date',
                          onTap: _showDatePicker,
                          isActive: hasDate,
                        ),
                        const SizedBox(width: 12),
                        _ActionButton(
                          icon: Icons.flag_outlined,
                          label: 'Priority',
                          onTap: _showPriorityMenu,
                          isActive: hasPriority,
                        ),
                        const SizedBox(width: 12),
                        _ActionButton(
                          icon: Icons.folder_outlined,
                          label: 'Project',
                          onTap: _showProjectPicker,
                          isActive: _selectedProjectId != null,
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            // Save Button - Fixed at bottom
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: QuickAddColors.background(context),
                border: Border(
                  top: BorderSide(
                    color: QuickAddColors.border(context),
                    width: 0.5,
                  ),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed:
                      _inputText.isNotEmpty && !_isSaving && !_isSuccess
                          ? _saveTask
                          : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: QuickAddColors.primary,
                    disabledBackgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.grey.shade200,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _isSuccess
                        ? const Icon(
                            Icons.check_rounded,
                            key: ValueKey('success'),
                            color: Colors.white,
                            size: 28,
                          )
                        : _isSaving
                            ? const SizedBox(
                                key: ValueKey('loading'),
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Create Task',
                                key: ValueKey('text'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Quick action button widget
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: Material(
        color: isActive
            ? QuickAddColors.primary.withValues(alpha: 0.1)
            : isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: isActive
                      ? QuickAddColors.primary
                      : QuickAddColors.textSecondary(context),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isActive
                        ? QuickAddColors.primary
                        : QuickAddColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
