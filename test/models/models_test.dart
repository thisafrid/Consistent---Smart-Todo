import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo/models/models.dart';

void main() {
  group('Task Model', () {
    test('creates task with required fields', () {
      final task = Task(
        id: '123',
        title: 'Buy milk',
        createdAt: DateTime(2024, 1, 1),
      );

      expect(task.id, '123');
      expect(task.title, 'Buy milk');
      expect(task.priority, TaskPriority.none);
      expect(task.status, TaskStatus.pending);
    });

    test('Task.create generates unique id', () {
      final task1 = Task.create(title: 'Task 1');
      final task2 = Task.create(title: 'Task 2');

      expect(task1.id, isNot(equals(task2.id)));
    });

    test('copyWith preserves unchanged fields', () {
      final original = Task(
        id: '123',
        title: 'Original',
        createdAt: DateTime(2024, 1, 1),
        priority: TaskPriority.high,
        tags: ['work'],
      );

      final updated = original.copyWith(title: 'Updated');

      expect(updated.title, 'Updated');
      expect(updated.priority, TaskPriority.high);
      expect(updated.tags, ['work']);
    });

    test('complete() sets status and completedAt', () {
      final task = Task.create(title: 'Test');
      final completed = task.complete();

      expect(completed.status, TaskStatus.completed);
      expect(completed.completedAt, isNotNull);
    });

    test('JSON serialization roundtrip', () {
      final original = Task(
        id: '123',
        title: 'Test Task',
        createdAt: DateTime(2024, 1, 15, 10, 30),
        dueDate: DateTime(2024, 1, 20),
        dueTime: const TimeOfDay(hour: 14, minute: 30),
        priority: TaskPriority.high,
        tags: ['work', 'urgent'],
        estimatedDuration: const Duration(minutes: 30),
      );

      final json = original.toJson();
      final restored = Task.fromJson(json);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.dueDate?.day, original.dueDate?.day);
      expect(restored.dueTime?.hour, original.dueTime?.hour);
      expect(restored.priority, original.priority);
      expect(restored.tags, original.tags);
      expect(restored.estimatedDuration?.inMinutes, 30);
    });

    test('priorityColor returns correct colors', () {
      expect(
        Task.create(title: 't', priority: TaskPriority.urgent).priorityColor,
        const Color(0xFFE53935),
      );
      expect(
        Task.create(title: 't', priority: TaskPriority.high).priorityColor,
        const Color(0xFFFF9800),
      );
    });
  });

  group('RecurringPattern Model', () {
    test('fromPhrase parses "daily"', () {
      final pattern = RecurringPattern.fromPhrase('daily');

      expect(pattern.type, RecurrenceType.daily);
      expect(pattern.interval, 1);
    });

    test('fromPhrase parses "every Monday"', () {
      final pattern = RecurringPattern.fromPhrase('every Monday');

      expect(pattern.type, RecurrenceType.weekly);
      expect(pattern.weekdays, contains(Weekday.monday));
    });

    test('fromPhrase parses "weekday"', () {
      final pattern = RecurringPattern.fromPhrase('every weekday');

      expect(pattern.weekdays.length, 5);
      expect(pattern.weekdays, contains(Weekday.monday));
      expect(pattern.weekdays, contains(Weekday.friday));
      expect(pattern.weekdays, isNot(contains(Weekday.saturday)));
    });

    test('fromPhrase parses "every 2 weeks"', () {
      final pattern = RecurringPattern.fromPhrase('every 2 weeks');

      expect(pattern.type, RecurrenceType.weekly);
      expect(pattern.interval, 2);
    });

    test('getNextOccurrence calculates correctly for daily', () {
      const pattern = RecurringPattern(
        type: RecurrenceType.daily,
        interval: 1,
      );

      final today = DateTime(2024, 1, 15);
      final next = pattern.getNextOccurrence(today);

      expect(next.day, 16);
    });

    test('toHumanReadable returns readable string', () {
      const pattern = RecurringPattern(
        type: RecurrenceType.weekly,
        weekdays: [Weekday.monday, Weekday.wednesday, Weekday.friday],
      );

      final readable = pattern.toHumanReadable();
      expect(readable, contains('Monday'));
      expect(readable, contains('Friday'));
    });

    test('JSON serialization roundtrip', () {
      final original = RecurringPattern(
        type: RecurrenceType.weekly,
        interval: 2,
        weekdays: [Weekday.monday, Weekday.friday],
        endDate: DateTime(2024, 12, 31),
      );

      final json = original.toJson();
      final restored = RecurringPattern.fromJson(json);

      expect(restored.type, original.type);
      expect(restored.interval, original.interval);
      expect(restored.weekdays, original.weekdays);
      expect(restored.endDate?.day, original.endDate?.day);
    });
  });

  group('NLPToken Model', () {
    test('NLPToken.text creates text token', () {
      final token = NLPToken.text('hello', 0);

      expect(token.type, TokenType.text);
      expect(token.normalizedText, 'hello');
      expect(token.confidence, TokenConfidence.exact);
    });

    test('NLPToken.date creates date token with parsed value', () {
      final date = DateTime(2024, 1, 15);
      final token = NLPToken.date('tomorrow', 0, date, TokenConfidence.exact);

      expect(token.type, TokenType.date);
      expect(token.parsedValue, date);
    });

    test('NLPToken.time creates time token', () {
      final token = NLPToken.time('3pm', 0, 15, 0, TokenConfidence.exact);

      expect(token.type, TokenType.time);
      expect((token.parsedValue as Map)['hour'], 15);
      expect((token.parsedValue as Map)['minute'], 0);
    });

    test('NLPToken.tag removes # prefix', () {
      final token = NLPToken.tag('#work', 0);

      expect(token.type, TokenType.tag);
      expect(token.parsedValue, 'work');
      expect(token.normalizedText, 'work');
    });

    test('NLPToken.duration stores duration correctly', () {
      final token = NLPToken.duration(
        '~30min',
        0,
        const Duration(minutes: 30),
        TokenConfidence.exact,
      );

      expect(token.type, TokenType.duration);
      expect((token.parsedValue as Duration).inMinutes, 30);
    });

    test('isMetadata returns true for non-text tokens', () {
      expect(NLPToken.text('hello', 0).isMetadata, false);
      expect(NLPToken.tag('#work', 0).isMetadata, true);
      expect(
        NLPToken.date('tomorrow', 0, DateTime.now(), TokenConfidence.exact)
            .isMetadata,
        true,
      );
    });
  });

  group('QuickAddParseResult Model', () {
    test('empty() creates empty result', () {
      final result = QuickAddParseResult.empty();

      expect(result.originalInput, '');
      expect(result.extractedTitle, '');
      expect(result.isValid, false);
    });

    test('error() creates error result with ambiguity', () {
      final result = QuickAddParseResult.error('input', 'Something went wrong');

      expect(result.confidence, ParseConfidence.low);
      expect(result.ambiguities.length, 1);
      expect(result.ambiguities[0].reason, 'Something went wrong');
    });

    test('hasMetadata detects metadata presence', () {
      expect(QuickAddParseResult.empty().hasMetadata, false);

      final withDate = QuickAddParseResult(
        originalInput: 'test',
        extractedTitle: 'test',
        dueDate: DateTime.now(),
      );
      expect(withDate.hasMetadata, true);

      final withTags = QuickAddParseResult(
        originalInput: 'test',
        extractedTitle: 'test',
        tags: ['work'],
      );
      expect(withTags.hasMetadata, true);
    });

    test('toTask creates task correctly', () {
      final result = QuickAddParseResult(
        originalInput: 'buy milk tomorrow #grocery',
        extractedTitle: 'buy milk',
        dueDate: DateTime(2024, 1, 16),
        tags: ['grocery'],
        priority: TaskPriority.medium,
      );

      final task = result.toTask();

      expect(task.title, 'buy milk');
      expect(task.dueDate?.day, 16);
      expect(task.tags, ['grocery']);
      expect(task.priority, TaskPriority.medium);
      expect(task.sourceText, 'buy milk tomorrow #grocery');
    });

    test('buildPreview formats correctly', () {
      final result = QuickAddParseResult(
        originalInput: 'test',
        extractedTitle: 'Buy groceries',
        dueDate: DateTime.now().add(const Duration(days: 1)),
        dueTime: const TimeOfDay(hour: 15, minute: 0),
        priority: TaskPriority.high,
        tags: ['shopping'],
      );

      final preview = result.buildPreview();

      expect(preview, contains('Buy groceries'));
      expect(preview, contains('📅'));
      expect(preview, contains('⏰'));
      expect(preview, contains('🟠')); // High priority
      expect(preview, contains('#shopping'));
    });

    test('JSON serialization roundtrip', () {
      final original = QuickAddParseResult(
        originalInput: 'buy milk tomorrow 3pm',
        extractedTitle: 'buy milk',
        dueDate: DateTime(2024, 1, 16),
        dueTime: const TimeOfDay(hour: 15, minute: 0),
        priority: TaskPriority.high,
        tags: ['grocery'],
        estimatedDuration: const Duration(minutes: 30),
        confidence: ParseConfidence.high,
      );

      final json = original.toJson();
      final restored = QuickAddParseResult.fromJson(json);

      expect(restored.extractedTitle, original.extractedTitle);
      expect(restored.dueDate?.day, original.dueDate?.day);
      expect(restored.dueTime?.hour, original.dueTime?.hour);
      expect(restored.priority, original.priority);
      expect(restored.tags, original.tags);
    });
  });
}
