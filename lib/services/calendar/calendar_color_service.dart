import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../../models/project.dart';

/// Color mode for calendar task display
enum CalendarColorMode {
  priority,
  project,
  tag,
}

/// Service for determining task colors in calendar views
class CalendarColorService {
  CalendarColorService._();

  /// Primary color scheme for priority-based coloring
  static const Color urgentColor = Color(0xFFE53935); // Red
  static const Color highColor = Color(0xFFE53935); // Red
  static const Color mediumColor = Color(0xFFF97316); // Orange
  static const Color lowColor = Color(0xFF9E9E9E); // Grey
  static const Color noneColor = Color(0xFF9E9E9E); // Grey
  static const Color defaultColor = Color(0xFF64B5F6); // Blue

  /// Project color palette for auto-assignment
  static const List<Color> projectPalette = [
    Color(0xFF42A5F5), // Blue
    Color(0xFF66BB6A), // Green
    Color(0xFFAB47BC), // Purple
    Color(0xFFFF7043), // Deep Orange
    Color(0xFF26A69A), // Teal
    Color(0xFFEC407A), // Pink
    Color(0xFFFFCA28), // Amber
    Color(0xFF5C6BC0), // Indigo
    Color(0xFF26C6DA), // Cyan
    Color(0xFF9CCC65), // Light Green
    Color(0xFFF06292), // Light Pink
    Color(0xFFFFB74D), // Orange
  ];

  /// Get task color based on the selected mode
  static Color getTaskColor(
    Task task,
    CalendarColorMode mode, {
    Project? project,
  }) {
    switch (mode) {
      case CalendarColorMode.priority:
        return _getColorForPriority(task);
      case CalendarColorMode.project:
        return _getColorForProject(task, project);
      case CalendarColorMode.tag:
        return _getColorForTag(task);
    }
  }

  /// Get color based on task priority
  static Color _getColorForPriority(Task task) {
    return task.priorityColor;
  }

  /// Get color based on task project
  static Color _getColorForProject(Task task, Project? project) {
    if (task.projectId != null && project != null) {
      return project.color;
    }
    return defaultColor;
  }

  /// Get color based on task tags (uses first tag)
  static Color _getColorForTag(Task task) {
    if (task.tags.isEmpty) {
      return defaultColor;
    }

    // Use deterministic hash-based color for consistency
    final firstTag = task.tags.first;
    return _hashToColor(firstTag);
  }

  /// Generate a color from a string hash (deterministic)
  static Color _hashToColor(String text) {
    // Simple hash function
    int hash = 0;
    for (int i = 0; i < text.length; i++) {
      hash = text.codeUnitAt(i) + ((hash << 5) - hash);
    }

    // Convert to index in project palette
    final index = hash.abs() % projectPalette.length;
    return projectPalette[index];
  }

  /// Get readable text color for given background
  static Color getTextColor(Color backgroundColor) {
    // Calculate luminance
    final luminance = backgroundColor.computeLuminance();
    // Return dark text for light backgrounds, light text for dark
    return luminance > 0.5 ? Colors.black87 : Colors.white;
  }

  /// Get mode display name
  static String getModeName(CalendarColorMode mode) {
    switch (mode) {
      case CalendarColorMode.priority:
        return 'Priority';
      case CalendarColorMode.project:
        return 'Project';
      case CalendarColorMode.tag:
        return 'Tag';
    }
  }

  /// Get mode description
  static String getModeDescription(CalendarColorMode mode) {
    switch (mode) {
      case CalendarColorMode.priority:
        return 'Color tasks by their priority level';
      case CalendarColorMode.project:
        return 'Color tasks by their assigned project';
      case CalendarColorMode.tag:
        return 'Color tasks by their primary tag';
    }
  }
}
