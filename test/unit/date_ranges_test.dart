import 'package:flutter_test/flutter_test.dart';
import 'package:mani_aashaan/utils/date_ranges.dart';

void main() {
  group('Calendar date helpers', () {
    test('startOfDay removes the time component', () {
      final result = startOfDay(DateTime(2026, 11, 4, 15, 45, 30, 123));

      expect(result, DateTime(2026, 11, 4));
      expect(result.hour, 0);
      expect(result.minute, 0);
      expect(result.second, 0);
      expect(result.millisecond, 0);
    });

    test('addCalendarDays crosses month and year boundaries', () {
      expect(addCalendarDays(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 1));
      expect(addCalendarDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
      expect(addCalendarDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
      expect(addCalendarDays(DateTime(2024, 2, 28), 1), DateTime(2024, 2, 29));
    });

    test('addCalendarDays always returns local midnight', () {
      final result = addCalendarDays(DateTime(2026, 11, 4, 23, 59), 1);

      expect(result, DateTime(2026, 11, 5));
      expect(result.hour, 0);
    });

    test('startOfWeek returns Monday midnight for every weekday', () {
      final monday = DateTime(2026, 11, 2);

      for (var offset = 0; offset < 7; offset++) {
        final date = DateTime(2026, 11, 2 + offset, 18, 30);
        expect(startOfWeek(date), monday, reason: 'weekday ${date.weekday}');
      }
    });

    test('endOfWeek is the following Monday midnight', () {
      final end = endOfWeek(DateTime(2026, 11, 4, 10));

      expect(end, DateTime(2026, 11, 9));
      expect(end.weekday, DateTime.monday);
      expect(end.hour, 0);
    });

    test('month boundaries are the first day and next month start', () {
      expect(startOfMonth(DateTime(2026, 11, 30, 23)), DateTime(2026, 11, 1));
      expect(
        endOfMonthExclusive(DateTime(2026, 11, 30, 23)),
        DateTime(2026, 12, 1),
      );
      expect(
        endOfMonthExclusive(DateTime(2026, 12, 15)),
        DateTime(2027, 1, 1),
      );
    });
  });
}
