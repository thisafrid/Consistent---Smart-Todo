/// Accessibility Utilities
///
/// Helper functions and constants for WCAG 2.1 AA compliance.
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Accessibility utility functions and constants
class AccessibilityUtils {
  AccessibilityUtils._();

  /// Minimum touch target size per WCAG 2.1 AA (Material Design standard)
  static const double minTouchTarget = 48.0;

  /// Minimum spacing between touch targets
  static const double minTouchSpacing = 8.0;

  /// Check if reduced motion is enabled
  static bool isReducedMotionEnabled(BuildContext context) {
    return MediaQuery.of(context).disableAnimations;
  }

  /// Announce a message to screen readers
  static void announce(BuildContext context, String message) {
    SemanticsService.announce(message, TextDirection.ltr);
  }

  /// Get animation duration respecting reduced motion preference
  static Duration getAnimationDuration(
    BuildContext context, {
    Duration normal = const Duration(milliseconds: 300),
    Duration reduced = Duration.zero,
  }) {
    return isReducedMotionEnabled(context) ? reduced : normal;
  }

  /// Build a semantics wrapper for task items
  static Widget wrapTaskSemantics({
    required Widget child,
    required String title,
    required bool isCompleted,
    String? dueDate,
    String? priority,
    String? projectName,
  }) {
    final List<String> labelParts = [title];

    if (dueDate != null) {
      labelParts.add('due $dueDate');
    }

    if (priority != null && priority.toLowerCase() != 'none') {
      labelParts.add('$priority priority');
    }

    if (projectName != null) {
      labelParts.add('in $projectName');
    }

    labelParts.add(isCompleted ? 'completed' : 'not completed');

    return Semantics(
      label: labelParts.join(', '),
      hint: 'Double tap to view details. Swipe right to complete. Swipe left to delete.',
      button: true,
      enabled: true,
      child: child,
    );
  }
}

/// Extension for accessible touch targets
extension AccessibleWidget on Widget {
  /// Ensure widget has minimum touch target size
  Widget withMinTouchTarget({
    double minSize = AccessibilityUtils.minTouchTarget,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minSize,
        minHeight: minSize,
      ),
      child: this,
    );
  }
}

/// Semantic labels for common actions
class A11yLabels {
  A11yLabels._();

  // Navigation
  static const String search = 'Search tasks';
  static const String filter = 'Filter tasks';
  static const String settings = 'Settings';
  static const String recurringTasks = 'Recurring tasks';
  static const String addTask = 'Add new task';

  // Task actions
  static const String completeTask = 'Mark as complete';
  static const String deleteTask = 'Delete task';
  static const String editTask = 'Edit task';

  // Quick add
  static const String taskTitleField = 'Task title';
  static const String selectDate = 'Select due date';
  static const String selectPriority = 'Select priority';
  static const String moreOptions = 'More options';
  static const String saveTask = 'Save task';
  static const String voiceInput = 'Voice input';
}
