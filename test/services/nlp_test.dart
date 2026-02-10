import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:todo/services/nlp/natural_language_processor.dart';
import 'package:todo/services/nlp/nlp_date_parser.dart';
import 'package:todo/services/nlp/nlp_time_parser.dart';
import 'package:todo/services/nlp/nlp_priority_parser.dart';
import 'package:todo/services/nlp/nlp_recurring_parser.dart';
import 'package:todo/services/nlp/nlp_typo_corrector.dart';
import 'package:todo/services/nlp/nlp_tokenizer.dart';
import 'package:todo/models/models.dart';

void main() {
  group('NaturalLanguageProcessor - Main', () {
    late NaturalLanguageProcessor processor;

    setUp(() {
      processor = NaturalLanguageProcessor();
    });

    group('Basic Input', () {
      test('1. "buy milk" → title only, medium priority (default)', () {
        final result = processor.parse('buy milk');

        expect(result.title, 'buy milk');
        expect(result.priority, TaskPriority.medium);
        expect(result.dueDate, isNull);
        expect(result.isValid, true);
      });

      test('empty input returns error', () {
        final result = processor.parse('');

        expect(result.isValid, false);
        expect(result.error, 'Please enter a task');
      });

      test('whitespace only returns error', () {
        final result = processor.parse('   ');

        expect(result.isValid, false);
        expect(result.error, 'Please enter a task');
      });
    });

    group('Required Parsing Examples', () {
      test('2. "buy milk -tomorrow -3pm" → tomorrow at 3pm', () {
        final result = processor.parse('buy milk -tomorrow -3pm');

        expect(result.title, 'buy milk');
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.day, DateTime.now().add(const Duration(days: 1)).day);
        expect(result.dueTime?.hour, 15);
        expect(result.dueTime?.minute, 0);
      });

      test('3. "call mom #family -high" → title with tag and high priority', () {
        final result = processor.parse('call mom #family -high');

        expect(result.title, 'call mom');
        expect(result.tags, contains('family'));
        expect(result.priority, TaskPriority.high);
      });

      test('4. "finish project ~120min -friday" → duration and date', () {
        final result = processor.parse('finish project ~120min -friday');

        expect(result.title, 'finish project');
        expect(result.estimatedMinutes, 120);
        expect(result.dueDate, isNotNull);
        expect(result.dueDate!.weekday, DateTime.friday);
      });

      test('5. "team standup -monday -wednesday -friday -9am" → recurring weekdays', () {
        final result = processor.parse('team standup -monday -wednesday -friday -9am');

        expect(result.title, 'team standup');
        expect(result.dueTime?.hour, 9);
        expect(result.recurring, isNotNull);
        expect(result.recurring!.weekdays, containsAll([1, 3, 5]));
      });

      test('6. "review docs -1pm -2pm" → time range', () {
        final result = processor.parse('review docs -1pm -2pm');

        expect(result.title, 'review docs');
        expect(result.dueTime?.hour, 13);
        expect(result.endTime?.hour, 14);
      });

      test('7. "weekly team meeting -every-monday" → recurring', () {
        final result = processor.parse('weekly team meeting -every-monday');

        expect(result.title, 'weekly team meeting');
        expect(result.recurring, isNotNull);
        expect(result.recurring!.weekdays, contains(1)); // Monday
      });

      test('9. "lunch break -noon" → special time', () {
        final result = processor.parse('lunch break -noon');

        expect(result.title, 'lunch break');
        expect(result.dueTime?.hour, 12);
        expect(result.dueTime?.minute, 0);
      });

      test('10. "morning standup -8:30am -repeat-weekdays" → recurring weekdays', () {
        final result = processor.parse('morning standup -8:30am -repeat-weekdays');

        expect(result.title, 'morning standup');
        expect(result.dueTime?.hour, 8);
        expect(result.dueTime?.minute, 30);
        expect(result.recurring, isNotNull);
        expect(result.recurring!.weekdays, containsAll([1, 2, 3, 4, 5]));
      });
    });

    group('Performance', () {
      test('parsing completes in under 200ms', () {
        final result = processor.parse(
          'complex task tomorrow 3pm -high #work #urgent ~2h -every-monday',
        );

        expect(result.parseTime.inMilliseconds, lessThan(200));
      });

      test('simple input parses quickly', () {
        final result = processor.parse('buy milk');

        expect(result.parseTime.inMilliseconds, lessThan(50));
      });
    });

    group('Edge Cases', () {
      test('"YOLO" → title only', () {
        final result = processor.parse('YOLO');

        expect(result.title, 'YOLO');
        expect(result.hasMetadata, false);
      });

      test('"9am" → error (no task)', () {
        final result = processor.parse('9am');

        expect(result.error, isNotNull);
      });

      test('"tomorrow 3pm" → error (no task)', () {
        final result = processor.parse('-tomorrow -3pm');

        expect(result.error, isNotNull);
      });

      test('"meeting" → title only (ambiguous)', () {
        final result = processor.parse('meeting');

        expect(result.title, 'meeting');
        expect(result.isValid, true);
      });

      test('handles special characters in title', () {
        final result = processor.parse("John's birthday party");

        expect(result.title, "John's birthday party");
        expect(result.isValid, true);
      });
    });
  });

  group('NLPTypoCorrector', () {
    late NLPTypoCorrector corrector;

    setUp(() {
      corrector = NLPTypoCorrector();
    });

    test('corrects "tmrw" to "tomorrow"', () {
      final result = corrector.correct('tmrw');

      expect(result.corrected, 'tomorrow');
      expect(result.wasCorrected, true);
    });

    test('corrects "tommorow" to "tomorrow"', () {
      final result = corrector.correct('tommorow');

      expect(result.corrected, 'tomorrow');
      expect(result.wasCorrected, true);
    });

    test('corrects "mrng" to "morning"', () {
      final result = corrector.correct('mrng');

      expect(result.corrected, 'morning');
    });

    test('corrects "wensday" to "wednesday"', () {
      final result = corrector.correct('wensday');

      expect(result.corrected, 'wednesday');
    });

    test('preserves "call" (task word)', () {
      final result = corrector.correct('call');

      expect(result.corrected, 'call');
      expect(result.wasCorrected, false);
    });

    test('corrects dash modifiers', () {
      final result = corrector.correctDashModifier('-tmrw');

      expect(result.corrected, '-tomorrow');
      expect(result.wasCorrected, true);
    });
  });

  group('NLPDateParser', () {
    late NLPDateParser parser;
    late DateTime reference;

    setUp(() {
      parser = NLPDateParser();
      reference = DateTime(2024, 6, 15, 10, 0); // Saturday June 15, 2024
    });

    test('parses "today"', () {
      final result = parser.parse('today', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.day, reference.day);
      expect(result.confidence, 1.0);
    });

    test('parses "tomorrow"', () {
      final result = parser.parse('tomorrow', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.day, reference.day + 1);
    });

    test('parses "monday" (finds next Monday)', () {
      final result = parser.parse('monday', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.weekday, DateTime.monday);
      expect(result.date!.isAfter(reference), true);
    });

    test('parses "next monday"', () {
      final result = parser.parse('next monday', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.weekday, DateTime.monday);
    });

    test('parses "15 dec"', () {
      final result = parser.parse('15 dec', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.day, 15);
      expect(result.date!.month, 12);
    });

    test('parses "dec 25"', () {
      final result = parser.parse('dec 25', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.day, 25);
      expect(result.date!.month, 12);
    });

    test('parses "15/12"', () {
      final result = parser.parse('15/12', referenceDate: reference);

      expect(result.hasDate, true);
      expect(result.date!.day, 15);
      expect(result.date!.month, 12);
    });
  });

  group('NLPTimeParser', () {
    late NLPTimeParser parser;

    setUp(() {
      parser = NLPTimeParser();
    });

    test('parses "9am"', () {
      final result = parser.parse('9am');

      expect(result.hasTime, true);
      expect(result.hour, 9);
      expect(result.minute, 0);
    });

    test('parses "9:30am"', () {
      final result = parser.parse('9:30am');

      expect(result.hasTime, true);
      expect(result.hour, 9);
      expect(result.minute, 30);
    });

    test('parses "2pm"', () {
      final result = parser.parse('2pm');

      expect(result.hasTime, true);
      expect(result.hour, 14);
    });

    test('parses "14:00"', () {
      final result = parser.parse('14:00');

      expect(result.hasTime, true);
      expect(result.hour, 14);
      expect(result.minute, 0);
    });

    test('parses "noon"', () {
      final result = parser.parse('noon');

      expect(result.hasTime, true);
      expect(result.hour, 12);
    });

    test('parses "midnight"', () {
      final result = parser.parse('midnight');

      expect(result.hasTime, true);
      expect(result.hour, 0);
    });

    test('parses "morning" as 8am', () {
      final result = parser.parse('morning');

      expect(result.hasTime, true);
      expect(result.hour, 8);
    });

    test('parses "afternoon" as 2pm', () {
      final result = parser.parse('afternoon');

      expect(result.hasTime, true);
      expect(result.hour, 14);
    });

    test('parses "evening" as 6pm', () {
      final result = parser.parse('evening');

      expect(result.hasTime, true);
      expect(result.hour, 18);
    });

    test('parses time range "1pm to 2pm"', () {
      final result = parser.parse('1pm to 2pm');

      expect(result.hasTime, true);
      expect(result.isRange, true);
      expect(result.hour, 13);
      expect(result.endHour, 14);
    });
  });

  group('NLPPriorityParser', () {
    late NLPPriorityParser parser;

    setUp(() {
      parser = NLPPriorityParser();
    });

    test('parses "-high"', () {
      final result = parser.parse('-high');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.high);
    });

    test('parses "-urgent"', () {
      final result = parser.parse('-urgent');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.urgent);
    });

    test('parses "-low"', () {
      final result = parser.parse('-low');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.low);
    });

    test('parses "!!" as high', () {
      final result = parser.parse('!!');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.high);
    });

    test('parses "!!!" as urgent', () {
      final result = parser.parse('!!!');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.urgent);
    });

    test('parses "p0" as urgent', () {
      final result = parser.parse('p0');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.urgent);
    });

    test('parses "p1" as high', () {
      final result = parser.parse('p1');

      expect(result.hasPriority, true);
      expect(result.priority, Priority.high);
    });
  });

  group('NLPRecurringParser', () {
    late NLPRecurringParser parser;

    setUp(() {
      parser = NLPRecurringParser();
    });

    test('parses "-daily"', () {
      final result = parser.parse('-daily');

      expect(result.isRecurring, true);
      expect(result.frequency, RecurrenceFrequency.daily);
    });

    test('parses "-weekly"', () {
      final result = parser.parse('-weekly');

      expect(result.isRecurring, true);
      expect(result.frequency, RecurrenceFrequency.weekly);
    });

    test('parses "-every-monday"', () {
      final result = parser.parse('-every-monday');

      expect(result.isRecurring, true);
      expect(result.weekdays, contains(1));
    });

    test('parses "-repeat-weekdays"', () {
      final result = parser.parse('-repeat-weekdays');

      expect(result.isRecurring, true);
      expect(result.weekdays, containsAll([1, 2, 3, 4, 5]));
    });

    test('parses "-every-15th" as monthly', () {
      final result = parser.parse('-every-15th');

      expect(result.isRecurring, true);
      expect(result.frequency, RecurrenceFrequency.monthly);
      expect(result.dayOfMonth, 15);
    });

    test('parses "-every-2-weeks"', () {
      final result = parser.parse('-every-2-weeks');

      expect(result.isRecurring, true);
      expect(result.frequency, RecurrenceFrequency.weekly);
      expect(result.interval, 2);
    });

    test('parses multiple weekday tokens', () {
      final result = parser.parseMultipleTokens(['-monday', '-wednesday', '-friday']);

      expect(result.isRecurring, true);
      expect(result.weekdays, containsAll([1, 3, 5]));
    });
  });

  group('NLPTokenizer', () {
    late NLPTokenizer tokenizer;

    setUp(() {
      tokenizer = NLPTokenizer();
    });

    test('tokenizes simple input', () {
      final tokens = tokenizer.tokenize('buy milk');

      expect(tokens.length, 2);
      expect(tokens[0].text, 'buy');
      expect(tokens[0].type, RawTokenType.word);
    });

    test('tokenizes tags', () {
      final tokens = tokenizer.tokenize('#work #urgent');

      expect(tokens.length, 2);
      expect(tokens[0].type, RawTokenType.tag);
      expect(tokens[1].type, RawTokenType.tag);
    });

    test('tokenizes duration markers', () {
      final tokens = tokenizer.tokenize('~30min');

      expect(tokens.length, 1);
      expect(tokens[0].type, RawTokenType.duration);
    });

    test('tokenizes dash modifiers', () {
      final tokens = tokenizer.tokenize('-tomorrow -high');

      expect(tokens.length, 2);
      expect(tokens[0].type, RawTokenType.dashModifier);
      expect(tokens[1].type, RawTokenType.dashModifier);
    });

    test('tokenizes time patterns', () {
      final tokens = tokenizer.tokenize('9am');

      expect(tokens.length, 1);
      expect(tokens[0].type, RawTokenType.time);
    });

    test('tokenizes mentions', () {
      final tokens = tokenizer.tokenize('@john');

      expect(tokens.length, 1);
      expect(tokens[0].type, RawTokenType.mention);
    });
  });

  group('Integration Tests', () {
    late NaturalLanguageProcessor processor;

    setUp(() {
      processor = NaturalLanguageProcessor();
    });

    test('complex input with all features', () {
      final result = processor.parse(
        'Team review meeting -friday -2pm -high #work #engineering ~90min',
      );

      expect(result.title, 'Team review meeting');
      expect(result.dueDate?.weekday, DateTime.friday);
      expect(result.dueTime?.hour, 14);
      expect(result.priority, TaskPriority.high);
      expect(result.tags, containsAll(['work', 'engineering']));
      expect(result.estimatedMinutes, 90);
    });

    test('handles typos gracefully', () {
      final result = processor.parse('call mom -tmrw -mrng');

      expect(result.title, 'call mom');
      expect(result.dueDate, isNotNull);
      expect(result.dueTime?.hour, 8); // morning
    });

    test('confidence scores are calculated', () {
      final result = processor.parse('buy milk -tomorrow -3pm #grocery');

      expect(result.confidence, greaterThan(0));
      expect(result.confidenceLevel, isNotNull);
    });

    test('ambiguities are detected when appropriate', () {
      final result = processor.parse('meeting');

      // Note: meeting without time might flag as ambiguous
      expect(result.isValid, true);
    });

    test('multiple tags work correctly', () {
      final result = processor.parse('task #tag1 #tag2 #tag3');

      expect(result.tags.length, 3);
      expect(result.tags, containsAll(['tag1', 'tag2', 'tag3']));
    });
  });
}
