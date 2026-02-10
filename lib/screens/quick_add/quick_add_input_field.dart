/// Quick Add Input Field
///
/// Main text input with auto-focus, placeholder, and keyboard handling.
library;

import 'package:flutter/material.dart';
import 'quick_add_theme.dart';

/// Text input field for Quick Add
class QuickAddInputField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  final bool enabled;
  final String hintText;
  final VoidCallback? onVoiceTap;
  final bool isListening;

  const QuickAddInputField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.hintText = "New task",
    this.onVoiceTap,
    this.isListening = false,
  });

  @override
  State<QuickAddInputField> createState() => _QuickAddInputFieldState();
}

class _QuickAddInputFieldState extends State<QuickAddInputField> {
  @override
  void initState() {
    super.initState();
    // Auto-focus after sheet animation completes (delay to prevent jank)
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && widget.enabled) {
        widget.focusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      style: QuickAddTypography.inputText.copyWith(
        color: QuickAddColors.textPrimary(context),
        fontSize: 18, // Slightly larger like Google Tasks
      ),
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      maxLines: null, // Auto grow
      minLines: 1,
      decoration: InputDecoration(
        hintText: widget.isListening ? 'Listening...' : widget.hintText,
        hintStyle: QuickAddTypography.inputHint.copyWith(
          color: widget.isListening 
              ? QuickAddColors.primary 
              : QuickAddColors.textSecondary(context).withValues(alpha: 0.7),
        ),
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        isDense: true,
        // Semantic label for screen readers
        labelText: 'Task title',
        floatingLabelBehavior: FloatingLabelBehavior.never,
        suffixIcon: widget.onVoiceTap != null 
            ? IconButton(
                icon: Icon(
                  widget.isListening ? Icons.mic : Icons.mic_none,
                  color: widget.isListening ? QuickAddColors.primary : QuickAddColors.textSecondary(context),
                ),
                tooltip: widget.isListening ? 'Stop listening' : 'Voice input',
                onPressed: widget.onVoiceTap,
              )
            : null,
      ),
      cursorColor: QuickAddColors.primary,
      cursorWidth: 2,
    );
  }
}
