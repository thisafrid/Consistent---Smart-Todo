import 'package:flutter_test/flutter_test.dart';
import 'package:todo/models/task.dart';
import 'package:todo/models/recurring_pattern.dart';
import 'package:todo/services/recurrence/recurrence_engine.dart';

void main() {
  const engine = RecurrenceEngine();

  group('RecurrenceEngine', () {
    group('completeRecurringTask', () {
      test('non-recurring task returns completed task only', () {
        final task = Task.create(title: 'One-time task');
        final result = engine.completeRecurringTask(task);

        expect(result.completedTask.isCompleted, true);
        expect(result.nextTask, null);
        expect(result.seriesEnded, true);
      });

      test('daily recurring task generates next occurrence', () {
        final task = Task.create(
          title: 'Daily task',
          dueDate: DateTime(2024, 1, 15),
          recurringPattern: RecurringPattern.daily(),
        );
        final result = engine.completeRecurringTask(task);

        expect(result.completedTask.isCompleted, true);
        expect(result.nextTask, isNotNull);
        expect(result.nextTask!.dueDate!.day, 16);
        expect(result.seriesEnded, false);
      });

      test('weekly recurring task generates next week occurrence', () {
        final task = Task.create(
          title: 'Weekly task',
          dueDate: DateTime(2024, 1, 15), // Monday
          recurringPattern: RecurringPattern.weekly(),
        );
        final result = engine.completeRecurringTask(task);

        expect(result.nextTask, isNotNull);
        expect(result.nextTask!.dueDate!.day, 22); // Next Monday
      });

      test('monthly recurring task generates next month occurrence', () {
        final task = Task.create(
          title: 'Monthly task',
          dueDate: DateTime(2024, 1, 15),
          recurringPattern: RecurringPattern.monthly(dayOfMonth: 15),
        );
        final result = engine.completeRecurringTask(task);

        expect(result.nextTask, isNotNull);
        expect(result.nextTask!.dueDate!.month, 2);
        expect(result.nextTask!.dueDate!.day, 15);
      });

      test('series ends after max occurrences', () {
        final task = Task(
          id: '1',
          title: 'Limited task',
          createdAt: DateTime.now(),
          dueDate: DateTime(2024, 1, 15),
          recurringPattern: RecurringPattern.daily().copyWith(
            endCondition: RecurrenceEndCondition.afterCount,
            maxOccurrences: 3,
          ),
          seriesCompletionCount: 2, // Already completed 2 times
        );
        final result = engine.completeRecurringTask(task);

        expect(result.nextTask, null);
        expect(result.seriesEnded, true);
      });

      test('series continues before max occurrences', () {
        final task = Task(
          id: '1',
          title: 'Limited task',
          createdAt: DateTime.now(),
          dueDate: DateTime(2024, 1, 15),
          recurringPattern: RecurringPattern.daily().copyWith(
            endCondition: RecurrenceEndCondition.afterCount,
            maxOccurrences: 10,
          ),
          seriesCompletionCount: 5,
        );
        final result = engine.completeRecurringTask(task);

        expect(result.nextTask, isNotNull);
        expect(result.seriesEnded, false);
      });

      test('skip mode updates due date without completing', () {
        final task = Task.create(
          title: 'Skip task',
          dueDate: DateTime(2024, 1, 15),
          recurringPattern: RecurringPattern.daily(),
        );
        final result = engine.completeRecurringTask(task, skipOnly: true);

        expect(result.completedTask.isCompleted, false);
        expect(result.completedTask.dueDate!.day, 16);
        expect(result.nextTask, null);
      });

      test('copies task properties to next occurrence', () {
        final task = Task.create(
          title: 'Task with props',
          description: 'Test description',
          dueDate: DateTime(2024, 1, 15),
          priority: TaskPriority.high,
          tags: ['work', 'important'],
          projectId: 'project-1',
          recurringPattern: RecurringPattern.daily(),
        );
        final result = engine.completeRecurringTask(task);

        expect(result.nextTask!.title, 'Task with props');
        expect(result.nextTask!.description, 'Test description');
        expect(result.nextTask!.priority, TaskPriority.high);
        expect(result.nextTask!.tags, ['work', 'important']);
        expect(result.nextTask!.projectId, 'project-1');
      });

      test('increments series completion count', () {
        final task = Task(
          id: '1',
          title: 'Recurring task',
          createdAt: DateTime.now(),
          dueDate: DateTime(2024, 1, 15),
          recurringPattern: RecurringPattern.daily(),
          seriesCompletionCount: 5,
          seriesId: 'series-1',
        );
        final result = engine.completeRecurringTask(task);

        expect(result.nextTask!.seriesCompletionCount, 6);
        expect(result.nextTask!.seriesId, 'series-1');
      });

      test('relative mode calculates from completion date', () {
        final task = Task.create(
          title: 'Relative task',
          dueDate: DateTime(2024, 1, 10),
          recurringPattern: RecurringPattern.daily(interval: 3, isRelative: true),
        );
        final completionDate = DateTime(2024, 1, 15);
        final result = engine.completeRecurringTask(
          task,
          completionDate: completionDate,
        );

        expect(result.nextTask!.dueDate!.day, 18); // 3 days after completion
      });
    });

    group('calculateNextDate', () {
      test('daily pattern adds interval days', () {
        final pattern = RecurringPattern.daily(interval: 2);
        final from = DateTime(2024, 1, 15);
        final result = engine.calculateNextDate(pattern, from);

        expect(result.day, 17);
      });

      test('weekly pattern with weekdays finds next occurrence', () {
        final pattern = RecurringPattern.weekly(
          weekdays: [Weekday.monday, Weekday.friday],
        );
        final from = DateTime(2024, 1, 15); // Monday
        final result = engine.calculateNextDate(pattern, from);

        expect(result.weekday, DateTime.friday);
        expect(result.day, 19);
      });

      test('monthly pattern handles day overflow', () {
        final pattern = RecurringPattern.monthly(dayOfMonth: 31);
        final from = DateTime(2024, 1, 31);
        final result = engine.calculateNextDate(pattern, from);

        expect(result.month, 2);
        expect(result.day, 29); // Leap year Feb
      });

      test('yearly pattern with Feb 29 on leap year', () {
        final pattern = RecurringPattern.yearly(monthOfYear: 2, dayOfMonth: 29);
        final from = DateTime(2024, 2, 29);
        final result = engine.calculateNextDate(pattern, from);

        expect(result.year, 2025);
        expect(result.month, 2);
        expect(result.day, 28); // 2025 is not a leap year
      });
    });

    group('getPreviewDates', () {
      test('generates correct number of preview dates', () {
        final pattern = RecurringPattern.daily();
        final from = DateTime(2024, 1, 1);
        final dates = engine.getPreviewDates(pattern, from, count: 5);

        expect(dates.length, 5);
        expect(dates[0].day, 2);
        expect(dates[4].day, 6);
      });

      test('respects max occurrences in preview', () {
        final pattern = RecurringPattern.daily().copyWith(
          endCondition: RecurrenceEndCondition.afterCount,
          maxOccurrences: 3,
        );
        final from = DateTime(2024, 1, 1);
        final dates = engine.getPreviewDates(pattern, from, count: 10);

        expect(dates.length, 3);
      });
    });

    group('edge cases', () {
      test('bi-weekly pattern works correctly', () {
        final pattern = RecurringPattern.weekly(interval: 2);
        final from = DateTime(2024, 1, 1);
        final result = engine.calculateNextDate(pattern, from);

        expect(result.day, 15); // 14 days later
      });

      test('every 3 months pattern', () {
        final pattern = RecurringPattern.monthly(interval: 3, dayOfMonth: 1);
        final from = DateTime(2024, 1, 1);
        final result = engine.calculateNextDate(pattern, from);

        expect(result.month, 4);
        expect(result.day, 1);
      });

      test('weekday pattern with all weekdays', () {
        final pattern = RecurringPattern.weekly(
          weekdays: [
            Weekday.monday,
            Weekday.tuesday,
            Weekday.wednesday,
            Weekday.thursday,
            Weekday.friday,
          ],
        );
        final monday = DateTime(2024, 1, 1); // Monday
        final result = engine.calculateNextDate(pattern, monday);

        expect(result.weekday, DateTime.tuesday);
      });

      test('weekend only pattern', () {
        final pattern = RecurringPattern.weekly(
          weekdays: [Weekday.saturday, Weekday.sunday],
        );
        final wednesday = DateTime(2024, 1, 3); // Wednesday
        final result = engine.calculateNextDate(pattern, wednesday);

        expect(result.weekday, DateTime.saturday);
      });
    });
  });

  group('RecurringPattern', () {
    group('toHumanReadable', () {
      test('daily returns "Daily"', () {
        final pattern = RecurringPattern.daily();
        expect(pattern.toHumanReadable(), 'Daily');
      });

      test('weekly returns "Weekly"', () {
        final pattern = RecurringPattern.weekly();
        expect(pattern.toHumanReadable(), 'Weekly');
      });

      test('monthly with day returns ordinal', () {
        final pattern = RecurringPattern.monthly(dayOfMonth: 15);
        expect(pattern.toHumanReadable().contains('15th'), true);
      });

      test('pattern with max occurrences shows count', () {
        final pattern = RecurringPattern.daily().copyWith(
          endCondition: RecurrenceEndCondition.afterCount,
          maxOccurrences: 10,
        );
        expect(pattern.toHumanReadable().contains('10 times'), true);
      });
    });

    group('shouldContinue', () {
      test('"never" end condition always continues', () {
        final pattern = RecurringPattern.daily();
        expect(pattern.shouldContinue(100), true);
      });

      test('"afterCount" stops after max', () {
        final pattern = RecurringPattern.daily().copyWith(
          endCondition: RecurrenceEndCondition.afterCount,
          maxOccurrences: 5,
        );
        expect(pattern.shouldContinue(4), true);
        expect(pattern.shouldContinue(5), false);
      });
    });

    group('getPreviewDates', () {
      test('generates sequential dates for daily', () {
        final pattern = RecurringPattern.daily();
        final dates = pattern.getPreviewDates(DateTime(2024, 1, 1), count: 3);

        expect(dates.length, 3);
        expect(dates[0], DateTime(2024, 1, 2));
        expect(dates[1], DateTime(2024, 1, 3));
        expect(dates[2], DateTime(2024, 1, 4));
      });
    });

    group('fromPhrase', () {
      test('parses "daily"', () {
        final pattern = RecurringPattern.fromPhrase('daily');
        expect(pattern.type, RecurrenceType.daily);
      });

      test('parses "every day"', () {
        final pattern = RecurringPattern.fromPhrase('every day');
        expect(pattern.type, RecurrenceType.daily);
      });

      test('parses "weekdays"', () {
        final pattern = RecurringPattern.fromPhrase('every weekday');
        expect(pattern.type, RecurrenceType.weekly);
        expect(pattern.weekdays.length, 5);
      });

      test('parses "every Monday"', () {
        final pattern = RecurringPattern.fromPhrase('every Monday');
        expect(pattern.type, RecurrenceType.weekly);
        expect(pattern.weekdays.contains(Weekday.monday), true);
      });

      test('parses "every 2 weeks"', () {
        final pattern = RecurringPattern.fromPhrase('every 2 weeks');
        expect(pattern.type, RecurrenceType.weekly);
        expect(pattern.interval, 2);
      });

      test('parses "after 3 days"', () {
        final pattern = RecurringPattern.fromPhrase('after 3 days');
        expect(pattern.endCondition, RecurrenceEndCondition.afterCompletion);
        expect(pattern.completionBasedDays, 3);
        expect(pattern.isRelative, true);
      });
    });
  });
}
