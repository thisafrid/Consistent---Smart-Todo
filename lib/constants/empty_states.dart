/// Empty States Constants
///
/// Centralized configuration for all empty state messages, icons, and properties.
/// This makes it easy to maintain consistent messaging across the app.
library;

import 'package:flutter/material.dart';

/// Configuration for an empty state
class EmptyStateConfig {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? actionLabel;
  final String semanticLabel;
  final String context;
  final String tone;

  const EmptyStateConfig({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.actionLabel,
    required this.semanticLabel,
    required this.context,
    required this.tone,
  });
}

/// All empty state configurations
class EmptyStates {
  EmptyStates._();

  /// HOME SCREEN - No Tasks At All
  /// Context: First-time user or deleted everything
  /// Tone: Peaceful, encouraging
  static const noTasks = EmptyStateConfig(
    title: 'Your mind is clear! 🧘',
    subtitle: 'Tap the + button to add your first task',
    icon: Icons.spa,
    actionLabel: null,
    semanticLabel: 'No tasks. Your mind is clear. Tap the plus button to add your first task.',
    context: 'First-time user or deleted everything',
    tone: 'Peaceful, encouraging',
  );

  /// HOME SCREEN - Filtered View No Results
  /// Context: User applied filters but no tasks match
  /// Tone: Helpful, not frustrating
  static const filteredNoResults = EmptyStateConfig(
    title: 'No tasks match your filters',
    subtitle: 'Try adjusting your filter criteria',
    icon: Icons.filter_list_off,
    actionLabel: 'Clear Filters',
    semanticLabel: 'No tasks match your filters. Try adjusting your filter criteria.',
    context: 'User applied filters but no tasks match',
    tone: 'Helpful, not frustrating',
  );

  /// SEARCH - No Results Found
  /// Context: Search query returned nothing
  /// Tone: Helpful, suggests alternatives
  /// Note: Query is dynamically inserted in the widget
  static const searchNoResults = EmptyStateConfig(
    title: 'No tasks found',
    subtitle: 'Try different keywords or check spelling',
    icon: Icons.search_off,
    actionLabel: 'Clear Search',
    semanticLabel: 'No tasks found. Try different keywords or check spelling.',
    context: 'Search query returned nothing',
    tone: 'Helpful, suggests alternatives',
  );

  /// PROJECT VIEW - Empty Project
  /// Context: Project exists but has no tasks
  /// Tone: Encouraging, action-oriented
  static const emptyProject = EmptyStateConfig(
    title: 'This project is empty',
    subtitle: 'Add tasks to start organizing',
    icon: Icons.folder_outlined,
    actionLabel: 'Add Task',
    semanticLabel: 'This project is empty. Add tasks to start organizing.',
    context: 'Project exists but has no tasks',
    tone: 'Encouraging, action-oriented',
  );

  /// LOGBOOK - No Completed Tasks
  /// Context: User hasn't completed any tasks yet
  /// Tone: Motivational, achievement-focused
  static const noCompleted = EmptyStateConfig(
    title: 'No completed tasks yet',
    subtitle: 'Completed tasks will appear here',
    icon: Icons.emoji_events_outlined,
    actionLabel: null,
    semanticLabel: 'No completed tasks yet. Completed tasks will appear here.',
    context: "User hasn't completed any tasks yet",
    tone: 'Motivational, achievement-focused',
  );

  /// TAGS VIEW - No Tagged Tasks
  /// Context: Viewing a tag with no tasks
  /// Tone: Instructive
  /// Note: Tag name is dynamically inserted in the widget
  static const noTaggedTasks = EmptyStateConfig(
    title: 'No tasks with this tag',
    subtitle: 'Create tasks and add the tag',
    icon: Icons.local_offer_outlined,
    actionLabel: 'Add Task',
    semanticLabel: 'No tasks with this tag. Create tasks and add the tag.',
    context: 'Viewing a tag with no tasks',
    tone: 'Instructive',
  );

  /// TODAY VIEW - Nothing Due Today
  /// Context: All tasks completed or nothing scheduled
  /// Tone: Celebratory, positive
  static const todayComplete = EmptyStateConfig(
    title: 'All clear for today! 🎉',
    subtitle: 'Enjoy your free time or plan ahead',
    icon: Icons.celebration,
    actionLabel: 'View Upcoming',
    semanticLabel: 'All clear for today! Enjoy your free time or plan ahead.',
    context: 'All tasks completed or nothing scheduled',
    tone: 'Celebratory, positive',
  );

  /// UPCOMING VIEW - No Upcoming Tasks
  static const noUpcoming = EmptyStateConfig(
    title: 'No upcoming tasks',
    subtitle: "You're all clear!",
    icon: Icons.calendar_today_outlined,
    actionLabel: null,
    semanticLabel: 'No upcoming tasks. You are all clear.',
    context: 'No tasks scheduled for upcoming days',
    tone: 'Positive, reassuring',
  );
}

/// Examples of good vs bad copy (for reference)
class EmptyStateCopyExamples {
  EmptyStateCopyExamples._();

  static const goodExamples = [
    "Your mind is clear! 🧘",
    "All clear for today! 🎉",
    "This project is waiting for tasks",
  ];

  static const badExamples = [
    "You have no tasks",
    "No tasks scheduled",
    "Empty project",
    "You haven't completed anything",
    "Nothing here",
  ];

  static const tips = [
    "Avoid blame language (\"You haven't...\")",
    "Avoid negative tone (\"Nothing here\")",
    "Avoid technical jargon",
    "Keep text concise",
    "Use positive, encouraging language",
    "Add emoji for visual interest where appropriate",
  ];
}
