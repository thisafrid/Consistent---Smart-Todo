import 'package:flutter_test/flutter_test.dart';
import 'package:todo/services/recurrence/date_calculator.dart';

void main() {
  group('DateCalculator', () {
    group('getValidDayInMonth', () {
      test('returns exact day when valid', () {
        final result = DateCalculator.getValidDayInMonth(2024, 1, 15);
        expect(result.day, 15);
        expect(result.month, 1);
        expect(result.year, 2024);
      });

      test('handles 31st in February (non-leap year) → 28th', () {
        final result = DateCalculator.getValidDayInMonth(2023, 2, 31);
        expect(result.day, 28);
        expect(result.month, 2);
        expect(result.year, 2023);
      });

      test('handles 31st in February (leap year) → 29th', () {
        final result = DateCalculator.getValidDayInMonth(2024, 2, 31);
        expect(result.day, 29);
        expect(result.month, 2);
        expect(result.year, 2024);
      });

      test('handles 31st in April → 30th', () {
        final result = DateCalculator.getValidDayInMonth(2024, 4, 31);
        expect(result.day, 30);
        expect(result.month, 4);
      });

      test('handles 31st in September → 30th', () {
        final result = DateCalculator.getValidDayInMonth(2024, 9, 31);
        expect(result.day, 30);
        expect(result.month, 9);
      });

      test('preserves time', () {
        final result = DateCalculator.getValidDayInMonth(2024, 1, 15, hour: 9, minute: 30);
        expect(result.hour, 9);
        expect(result.minute, 30);
      });

      test('handles month overflow', () {
        final result = DateCalculator.getValidDayInMonth(2024, 13, 15);
        expect(result.month, 1);
        expect(result.year, 2025);
      });
    });

    group('getNthWeekdayOfMonth', () {
      test('first Monday of January 2024', () {
        // January 1, 2024 is a Monday
        final result = DateCalculator.getNthWeekdayOfMonth(2024, 1, 1, 1);
        expect(result.day, 1);
        expect(result.weekday, DateTime.monday);
      });

      test('second Monday of January 2024', () {
        final result = DateCalculator.getNthWeekdayOfMonth(2024, 1, 1, 2);
        expect(result.day, 8);
        expect(result.weekday, DateTime.monday);
      });

      test('third Friday of January 2024', () {
        final result = DateCalculator.getNthWeekdayOfMonth(2024, 1, 5, 3);
        expect(result.day, 19);
        expect(result.weekday, DateTime.friday);
      });

      test('last Monday of January 2024', () {
        final result = DateCalculator.getNthWeekdayOfMonth(2024, 1, 1, -1);
        expect(result.day, 29);
        expect(result.weekday, DateTime.monday);
      });

      test('last Friday of February 2024 (leap year)', () {
        final result = DateCalculator.getNthWeekdayOfMonth(2024, 2, 5, -1);
        expect(result.day, 23);
        expect(result.weekday, DateTime.friday);
      });

      test('first Sunday of March 2024', () {
        final result = DateCalculator.getNthWeekdayOfMonth(2024, 3, 7, 1);
        expect(result.day, 3);
        expect(result.weekday, DateTime.sunday);
      });
    });

    group('getNextWeekday', () {
      test('next Monday from Friday', () {
        final friday = DateTime(2024, 1, 5); // Friday
        final result = DateCalculator.getNextWeekday(friday, [1]); // Monday
        expect(result.day, 8);
        expect(result.weekday, DateTime.monday);
      });

      test('next Friday from Monday', () {
        final monday = DateTime(2024, 1, 1); // Monday
        final result = DateCalculator.getNextWeekday(monday, [5]); // Friday
        expect(result.day, 5);
        expect(result.weekday, DateTime.friday);
      });

      test('next weekday from Mon/Wed/Fri list on Tuesday', () {
        final tuesday = DateTime(2024, 1, 2); // Tuesday
        final result = DateCalculator.getNextWeekday(tuesday, [1, 3, 5]);
        expect(result.day, 3); // Wednesday
        expect(result.weekday, DateTime.wednesday);
      });

      test('wraps to next week when past all weekdays', () {
        final saturday = DateTime(2024, 1, 6); // Saturday
        final result = DateCalculator.getNextWeekday(saturday, [1, 3, 5]); // Mon/Wed/Fri
        expect(result.day, 8); // Next Monday
        expect(result.weekday, DateTime.monday);
      });

      test('handles bi-weekly interval', () {
        final friday = DateTime(2024, 1, 5); // Friday
        final result = DateCalculator.getNextWeekday(friday, [5], intervalWeeks: 2);
        expect(result.day, 19); // Two Fridays later
        expect(result.weekday, DateTime.friday);
      });
    });

    group('handleLeapYear', () {
      test('Feb 29 in leap year stays Feb 29', () {
        final result = DateCalculator.handleLeapYear(2024, 2, 29);
        expect(result.day, 29);
        expect(result.month, 2);
      });

      test('Feb 29 in non-leap year becomes Feb 28', () {
        final result = DateCalculator.handleLeapYear(2023, 2, 29);
        expect(result.day, 28);
        expect(result.month, 2);
      });

      test('non-Feb dates are unchanged', () {
        final result = DateCalculator.handleLeapYear(2023, 3, 15);
        expect(result.day, 15);
        expect(result.month, 3);
      });
    });

    group('isLeapYear', () {
      test('2024 is a leap year', () {
        expect(DateCalculator.isLeapYear(2024), true);
      });

      test('2023 is not a leap year', () {
        expect(DateCalculator.isLeapYear(2023), false);
      });

      test('2000 is a leap year (divisible by 400)', () {
        expect(DateCalculator.isLeapYear(2000), true);
      });

      test('1900 is not a leap year (divisible by 100 but not 400)', () {
        expect(DateCalculator.isLeapYear(1900), false);
      });
    });

    group('skipToNextValidDate', () {
      test('returns future date when next is in past', () {
        final now = DateTime(2024, 6, 15);
        final result = DateCalculator.skipToNextValidDate(
          now,
          (from) => from.add(const Duration(days: 7)),
        );
        expect(result.isAfter(now), true);
      });
    });

    group('utility methods', () {
      test('isSameDay returns true for same day', () {
        final a = DateTime(2024, 1, 15, 10, 30);
        final b = DateTime(2024, 1, 15, 22, 45);
        expect(DateCalculator.isSameDay(a, b), true);
      });

      test('isSameDay returns false for different days', () {
        final a = DateTime(2024, 1, 15);
        final b = DateTime(2024, 1, 16);
        expect(DateCalculator.isSameDay(a, b), false);
      });

      test('daysBetween calculates correctly', () {
        final a = DateTime(2024, 1, 1);
        final b = DateTime(2024, 1, 10);
        expect(DateCalculator.daysBetween(a, b), 9);
      });

      test('lastDayOfMonth for February leap year', () {
        expect(DateCalculator.lastDayOfMonth(2024, 2), 29);
      });

      test('lastDayOfMonth for February non-leap year', () {
        expect(DateCalculator.lastDayOfMonth(2023, 2), 28);
      });

      test('lastDayOfMonth for December', () {
        expect(DateCalculator.lastDayOfMonth(2024, 12), 31);
      });
    });
  });
}
