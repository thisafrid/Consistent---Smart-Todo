import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'recurring_pattern.dart';

part 'task.g.dart';

/// Priority levels for tasks
@HiveType(typeId: 4)
enum TaskPriority {
  @HiveField(0)
  none,
  @HiveField(1)
  low,
  @HiveField(2)
  medium,
  @HiveField(3)
  high,
  @HiveField(4)
  urgent,
}

/// Status of a task
@HiveType(typeId: 5)
enum TaskStatus {
  @HiveField(0)
  pending,
  @HiveField(1)
  inProgress,
  @HiveField(2)
  completed,
  @HiveField(3)
  cancelled,
}

/// Represents a task in the todo application
@HiveType(typeId: 0)
@immutable
class Task {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String? description;

  @HiveField(3)
  final DateTime createdAt;

  @HiveField(4)
  final DateTime? dueDate;

  @HiveField(5)
  final TimeOfDay? dueTime;

  @HiveField(6)
  final TaskPriority priority;

  @HiveField(7)
  final TaskStatus status;

  @HiveField(8)
  final List<String> tags;

  @HiveField(9)
  final Duration? estimatedDuration;

  @HiveField(10)
  final RecurringPattern? recurringPattern;

  @HiveField(11)
  final String? parentTaskId; // For subtasks

  @HiveField(12, defaultValue: 0)
  final int sortOrder;

  @HiveField(13)
  final DateTime? completedAt;

  @HiveField(14)
  final String? sourceText; // Original input for learning

  @HiveField(15)
  final String? projectId;

  // New fields for recurring task series tracking

  @HiveField(16)
  final String? seriesId; // UUID linking all occurrences in a recurring series

  @HiveField(17, defaultValue: 0)
  final int seriesCompletionCount; // How many times this recurring pattern has been completed

  @HiveField(18)
  final String? originalTaskId; // ID of the first task in the series (for history)

  // Snooze tracking fields

  @HiveField(19)
  final DateTime? snoozedUntil; // When snooze expires

  @HiveField(20, defaultValue: 0)
  final int snoozeCount; // How many times task has been snoozed

  const Task({
    required this.id,
    required this.title,
    this.description,
    required this.createdAt,
    this.dueDate,
    this.dueTime,
    this.priority = TaskPriority.none,
    this.status = TaskStatus.pending,
    this.tags = const [],
    this.estimatedDuration,
    this.recurringPattern,
    this.parentTaskId,
    this.sortOrder = 0,
    this.completedAt,
    this.sourceText,
    this.projectId,
    this.seriesId,
    this.seriesCompletionCount = 0,
    this.originalTaskId,
    this.snoozedUntil,
    this.snoozeCount = 0,
  });

  /// Create a new task with a generated ID
  factory Task.create({
    required String title,
    String? description,
    DateTime? dueDate,
    TimeOfDay? dueTime,
    TaskPriority priority = TaskPriority.none,
    List<String> tags = const [],
    Duration? estimatedDuration,
    RecurringPattern? recurringPattern,
    String? parentTaskId,
    String? sourceText,
    String? projectId,
    String? seriesId,
    int seriesCompletionCount = 0,
    String? originalTaskId,
  }) {
    final taskId = DateTime.now().millisecondsSinceEpoch.toString();
    // If recurring and no seriesId, create one
    final effectiveSeriesId = recurringPattern != null
        ? (seriesId ?? taskId)
        : null;

    return Task(
      id: taskId,
      title: title,
      description: description,
      createdAt: DateTime.now(),
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      tags: tags,
      estimatedDuration: estimatedDuration,
      recurringPattern: recurringPattern,
      parentTaskId: parentTaskId,
      sourceText: sourceText,
      projectId: projectId,
      seriesId: effectiveSeriesId,
      seriesCompletionCount: seriesCompletionCount,
      originalTaskId:
          originalTaskId ?? (recurringPattern != null ? taskId : null),
    );
  }

  /// Create an empty task (useful for defaults)
  factory Task.empty() {
    return Task(id: '', title: '', createdAt: DateTime.now());
  }

  /// Whether the task is overdue
  bool get isOverdue {
    if (dueDate == null || status == TaskStatus.completed) return false;
    final now = DateTime.now();
    final dueDateTime = DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      dueTime?.hour ?? 23,
      dueTime?.minute ?? 59,
    );
    return now.isAfter(dueDateTime);
  }

  /// Whether the task is due today
  bool get isDueToday {
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate!.year == now.year &&
        dueDate!.month == now.month &&
        dueDate!.day == now.day;
  }

  /// Whether the task is due within the next hour
  bool get isDueWithinHour {
    if (dueDate == null) return false;
    final now = DateTime.now();
    final dueDateTime = DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      dueTime?.hour ?? 23,
      dueTime?.minute ?? 59,
    );
    final diff = dueDateTime.difference(now);
    return diff.inHours < 1 && !diff.isNegative;
  }

  /// Hours until task is due (negative if overdue)
  double get hoursUntilDue {
    if (dueDate == null) return double.infinity;
    final now = DateTime.now();
    final dueDateTime = DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      dueTime?.hour ?? 23,
      dueTime?.minute ?? 59,
    );
    final diff = dueDateTime.difference(now);
    return diff.inMinutes / 60.0;
  }

  /// Days overdue (0 if not overdue)
  int get daysOverdue {
    if (!isOverdue) return 0;
    final now = DateTime.now();
    final dueDateTime = DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      dueTime?.hour ?? 23,
      dueTime?.minute ?? 59,
    );
    return now.difference(dueDateTime).inDays;
  }

  /// Whether the task is a recurring task
  bool get isRecurring => recurringPattern != null;

  /// Whether the task is a subtask
  bool get isSubtask => parentTaskId != null;

  /// Whether the task is completed
  bool get isCompleted => status == TaskStatus.completed;

  /// Whether this task is part of a recurring series
  bool get isPartOfSeries => seriesId != null;

  /// Whether the task is currently snoozed
  bool get isSnoozed {
    if (snoozedUntil == null) return false;
    return DateTime.now().isBefore(snoozedUntil!);
  }

  /// Whether snooze limit is reached (max 3)
  bool get isSnoozeMaxed => snoozeCount >= 3;

  /// Get priority color for UI
  Color get priorityColor {
    switch (priority) {
      case TaskPriority.urgent:
      case TaskPriority.high:
        return const Color(0xFFE53935); // Red for High/Urgent
      case TaskPriority.medium:
        return const Color(0xFFF97316); // Orange for Medium
      case TaskPriority.low:
      case TaskPriority.none:
        return const Color(0xFF9E9E9E); // Grey for Low/None
    }
  }

  /// Get priority icon for UI
  String get priorityEmoji {
    switch (priority) {
      case TaskPriority.urgent:
      case TaskPriority.high:
        return '🔴';
      case TaskPriority.medium:
        return '🟠';
      case TaskPriority.low:
      case TaskPriority.none:
        return '⚪';
    }
  }

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? createdAt,
    DateTime? dueDate,
    TimeOfDay? dueTime,
    TaskPriority? priority,
    TaskStatus? status,
    List<String>? tags,
    Duration? estimatedDuration,
    RecurringPattern? recurringPattern,
    String? parentTaskId,
    int? sortOrder,
    DateTime? completedAt,
    String? sourceText,
    String? projectId,
    String? seriesId,
    int? seriesCompletionCount,
    String? originalTaskId,
    DateTime? snoozedUntil,
    int? snoozeCount,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      tags: tags ?? this.tags,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      recurringPattern: recurringPattern ?? this.recurringPattern,
      parentTaskId: parentTaskId ?? this.parentTaskId,
      sortOrder: sortOrder ?? this.sortOrder,
      completedAt: completedAt ?? this.completedAt,
      sourceText: sourceText ?? this.sourceText,
      projectId: projectId ?? this.projectId,
      seriesId: seriesId ?? this.seriesId,
      seriesCompletionCount:
          seriesCompletionCount ?? this.seriesCompletionCount,
      originalTaskId: originalTaskId ?? this.originalTaskId,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      snoozeCount: snoozeCount ?? this.snoozeCount,
    );
  }

  /// Mark task as completed
  Task complete() {
    return copyWith(status: TaskStatus.completed, completedAt: DateTime.now());
  }

  /// Create next recurring instance
  ///
  /// Returns null if the series should end (e.g., max occurrences reached)
  Task? createNextRecurrence({DateTime? completionDate}) {
    if (recurringPattern == null) return null;

    final newCompletionCount = seriesCompletionCount + 1;

    // Check if series should continue
    if (!recurringPattern!.shouldContinue(newCompletionCount)) {
      return null;
    }

    final effectiveCompletionDate = completionDate ?? DateTime.now();
    final nextDate = recurringPattern!.getNextOccurrence(
      dueDate ?? DateTime.now(),
      completionDate: effectiveCompletionDate,
    );

    // Check if we've exceeded end date
    if (recurringPattern!.endDate != null &&
        nextDate.isAfter(recurringPattern!.endDate!)) {
      return null;
    }

    return Task.create(
      title: title,
      description: description,
      dueDate: nextDate,
      dueTime: dueTime,
      priority: priority,
      tags: tags,
      estimatedDuration: estimatedDuration,
      recurringPattern: recurringPattern,
      parentTaskId: parentTaskId,
      projectId: projectId,
      seriesId: seriesId,
      seriesCompletionCount: newCompletionCount,
      originalTaskId: originalTaskId ?? id,
    );
  }

  /// Skip to next occurrence without marking complete
  ///
  /// Used for "skip" functionality - just moves due date forward
  Task skipToNextOccurrence() {
    if (recurringPattern == null) return this;

    final nextDate = recurringPattern!.getNextOccurrence(
      dueDate ?? DateTime.now(),
    );

    return copyWith(dueDate: nextDate);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
    'dueDate': dueDate?.toIso8601String(),
    'dueTime': dueTime != null ? '${dueTime!.hour}:${dueTime!.minute}' : null,
    'priority': priority.index,
    'status': status.index,
    'tags': tags,
    'estimatedDuration': estimatedDuration?.inMinutes,
    'recurringPattern': recurringPattern?.toJson(),
    'parentTaskId': parentTaskId,
    'sortOrder': sortOrder,
    'completedAt': completedAt?.toIso8601String(),
    'sourceText': sourceText,
    'projectId': projectId,
    'seriesId': seriesId,
    'seriesCompletionCount': seriesCompletionCount,
    'originalTaskId': originalTaskId,
  };

  factory Task.fromJson(Map<String, dynamic> json) {
    final timeStr = json['dueTime'] as String?;
    TimeOfDay? dueTime;
    if (timeStr != null) {
      final parts = timeStr.split(':');
      dueTime = TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    }

    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : null,
      dueTime: dueTime,
      priority: TaskPriority.values[json['priority'] as int? ?? 0],
      status: TaskStatus.values[json['status'] as int? ?? 0],
      tags: List<String>.from(json['tags'] as List? ?? []),
      estimatedDuration: json['estimatedDuration'] != null
          ? Duration(minutes: json['estimatedDuration'] as int)
          : null,
      recurringPattern: json['recurringPattern'] != null
          ? RecurringPattern.fromJson(
              json['recurringPattern'] as Map<String, dynamic>,
            )
          : null,
      parentTaskId: json['parentTaskId'] as String?,
      sortOrder: json['sortOrder'] as int? ?? 0,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
      sourceText: json['sourceText'] as String?,
      projectId: json['projectId'] as String?,
      seriesId: json['seriesId'] as String?,
      seriesCompletionCount: json['seriesCompletionCount'] as int? ?? 0,
      originalTaskId: json['originalTaskId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Task && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Task(id: $id, title: $title, status: $status, projectId: $projectId, seriesId: $seriesId)';
}
