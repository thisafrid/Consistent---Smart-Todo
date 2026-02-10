/// Recurrence Engine - Core logic for recurring task management
/// 
/// Handles:
/// - Completing recurring tasks and generating next occurrences
/// - Skip mode for moving to next date without completing
/// - Overdue task handling (skip to next valid date)
/// - Duplicate prevention for same-day completions
/// - Series end condition checking
library;

import 'dart:developer' as developer;
import '../../models/task.dart';
import '../../models/recurring_pattern.dart';
import 'date_calculator.dart';

/// Result of a recurring task completion
class RecurrenceCompletionResult {
  final Task completedTask;
  final Task? nextTask;
  final bool seriesEnded;
  final String? message;

  const RecurrenceCompletionResult({
    required this.completedTask,
    this.nextTask,
    this.seriesEnded = false,
    this.message,
  });
}

/// Core recurrence logic engine
class RecurrenceEngine {
  const RecurrenceEngine();

  /// Complete a recurring task and generate the next occurrence
  /// 
  /// [task] - The task being completed
  /// [completionDate] - When the task was completed (defaults to now)
  /// [skipOnly] - If true, just move to next date without marking complete
  /// 
  /// Returns the result containing completed task and optionally next task
  RecurrenceCompletionResult completeRecurringTask(
    Task task, {
    DateTime? completionDate,
    bool skipOnly = false,
  }) {
    if (!task.isRecurring) {
      developer.log(
        'Task is not recurring, returning completed task only',
        name: 'RecurrenceEngine',
      );
      return RecurrenceCompletionResult(
        completedTask: skipOnly ? task : task.complete(),
        seriesEnded: true,
      );
    }

    final pattern = task.recurringPattern!;
    final effectiveCompletionDate = completionDate ?? DateTime.now();

    // Prevent duplicate completions on same day
    if (!skipOnly && _wasCompletedToday(task, effectiveCompletionDate)) {
      developer.log(
        'Task already completed today, preventing duplicate',
        name: 'RecurrenceEngine',
      );
      return RecurrenceCompletionResult(
        completedTask: task,
        message: 'Task already completed today',
      );
    }

    if (skipOnly) {
      // Skip mode: just update due date, don't create new task
      final skippedTask = _skipToNextOccurrence(task, effectiveCompletionDate);
      return RecurrenceCompletionResult(
        completedTask: skippedTask,
        message: 'Skipped to next occurrence',
      );
    }

    // Mark current task as complete
    final completedTask = task.complete();

    // Generate next occurrence
    final nextTask = _generateNextOccurrence(task, effectiveCompletionDate);

    final seriesEnded = nextTask == null;
    
    developer.log(
      seriesEnded 
        ? 'Series ended after ${task.seriesCompletionCount + 1} completions'
        : 'Generated next occurrence: ${nextTask.dueDate}',
      name: 'RecurrenceEngine',
    );

    return RecurrenceCompletionResult(
      completedTask: completedTask,
      nextTask: nextTask,
      seriesEnded: seriesEnded,
      message: seriesEnded ? 'Recurring series completed' : null,
    );
  }

  /// Skip to next occurrence without completing
  Task _skipToNextOccurrence(Task task, DateTime from) {
    if (!task.isRecurring) return task;

    final nextDate = calculateNextDate(
      task.recurringPattern!,
      task.dueDate ?? from,
    );

    return task.copyWith(dueDate: nextDate);
  }

  /// Generate the next task in the recurring series
  Task? _generateNextOccurrence(Task task, DateTime completionDate) {
    return task.createNextRecurrence(completionDate: completionDate);
  }

  /// Check if task was already completed today
  bool _wasCompletedToday(Task task, DateTime now) {
    // If task is explicitly pending, it hasn't been completed "logically" yet,
    // so we should allow completion even if it has a stale completedAt date.
    if (!task.isCompleted || task.completedAt == null) return false;
    return DateCalculator.isSameDay(task.completedAt!, now);
  }

  /// Calculate next occurrence date based on pattern
  /// 
  /// Handles overdue tasks by skipping to the next valid future date
  DateTime calculateNextDate(
    RecurringPattern pattern,
    DateTime from, {
    DateTime? completionDate,
    bool skipToPast = false,
  }) {
    final now = DateTime.now();
    DateTime nextDate;

    // For completion-based patterns, always calculate from completion
    if (pattern.endCondition == RecurrenceEndCondition.afterCompletion) {
      nextDate = pattern.getNextOccurrence(
        from,
        completionDate: completionDate ?? now,
      );
    } else if (pattern.isRelative && completionDate != null) {
      // Relative mode: calculate from completion date
      nextDate = pattern.getNextOccurrence(from, completionDate: completionDate);
    } else {
      // Standard mode: calculate from due date
      nextDate = pattern.getNextOccurrence(from);
    }

    // If the calculated date is in the past, skip forward
    if (!skipToPast && nextDate.isBefore(now)) {
      nextDate = _skipToFutureDate(pattern, nextDate, now);
    }

    return nextDate;
  }

  /// Skip to the next valid date in the future
  DateTime _skipToFutureDate(RecurringPattern pattern, DateTime from, DateTime now) {
    return DateCalculator.skipToNextValidDate(
      now,
      (current) => pattern.getNextOccurrence(current),
    );
  }

  /// Check if the series should continue after completion
  bool shouldContinueSeries(RecurringPattern pattern, int completionCount) {
    return pattern.shouldContinue(completionCount);
  }

  /// Generate preview dates for a pattern
  /// 
  /// [from] - Starting date
  /// [count] - Number of dates to generate
  /// [pattern] - The recurrence pattern
  List<DateTime> getPreviewDates(
    RecurringPattern pattern,
    DateTime from, {
    int count = 5,
  }) {
    return pattern.getPreviewDates(from, count: count);
  }

  /// Get the next valid occurrence, handling overdue tasks
  /// 
  /// If a task is overdue, this skips to the next future occurrence
  /// rather than creating backlogged tasks
  DateTime getNextValidOccurrence(Task task) {
    if (!task.isRecurring || task.dueDate == null) {
      return DateTime.now().add(const Duration(days: 1));
    }

    final pattern = task.recurringPattern!;
    final now = DateTime.now();

    if (task.dueDate!.isAfter(now)) {
      // Not overdue, calculate normally
      return pattern.getNextOccurrence(task.dueDate!);
    }

    // Task is overdue, skip to next valid future date
    return _skipToFutureDate(pattern, task.dueDate!, now);
  }
}
