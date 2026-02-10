import 'package:flutter/material.dart';

/// A reusable selection dialog based on WhatTodo's SimpleDialog pattern.
/// 
/// Provides a clean, accessible way to select from a list of options
/// without the complexity of bottom sheets.
class SelectionDialog<T> extends StatelessWidget {
  final String title;
  final List<SelectionOption<T>> options;
  final T? selectedValue;
  final bool showSelectedCheck;

  const SelectionDialog({
    super.key,
    required this.title,
    required this.options,
    this.selectedValue,
    this.showSelectedCheck = true,
  });

  /// Show the selection dialog and return the selected value
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<SelectionOption<T>> options,
    T? selectedValue,
    bool showSelectedCheck = true,
  }) {
    return showDialog<T>(
      context: context,
      builder: (context) => SelectionDialog<T>(
        title: title,
        options: options,
        selectedValue: selectedValue,
        showSelectedCheck: showSelectedCheck,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return SimpleDialog(
      title: Text(
        title,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      children: options.map((option) {
        final isSelected = option.value == selectedValue;
        
        return SimpleDialogOption(
          onPressed: () => Navigator.pop(context, option.value),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              if (option.leading != null) ...[
                option.leading!,
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        color: isSelected 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    if (option.subtitle != null)
                      Text(
                        option.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (showSelectedCheck && isSelected)
                Icon(
                  Icons.check_rounded,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Represents a single option in the selection dialog
class SelectionOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;

  const SelectionOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
  });
}
