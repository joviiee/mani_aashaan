import 'package:flutter_test/flutter_test.dart';
import 'package:mani_aashaan/utils/date_ranges.dart';

void main() {
  group('ExpenseRepository date calculations (BUG-02)', () {
    test('week range starts at Monday midnight and spans exactly 7 days', () {
      // Wednesday 15:45:30
      final now = DateTime(2026, 11, 4, 15, 45, 30);
      final start = startOfWeek(now);
      final end = addCalendarDays(start, 7);

      expect(start, DateTime(2026, 11, 2));
      expect(start.hour, 0);
      expect(start.minute, 0);
      expect(start.second, 0);
      expect(start.weekday, DateTime.monday);

      expect(end, DateTime(2026, 11, 9));
      expect(end.hour, 0);
      expect(end.weekday, DateTime.monday);

      // Monday 08:00 is inside [start, end); the following Monday is not.
      final mondayMorning =
          DateTime(start.year, start.month, start.day, 8, 0);
      expect(mondayMorning.isBefore(end), isTrue);
      expect(end.isAfter(start), isTrue);
    });

    test('today range starts at midnight and is exactly one calendar day', () {
      final start = startOfDay(DateTime(2026, 11, 4, 15, 30));
      final end = addCalendarDays(start, 1);

      expect(start, DateTime(2026, 11, 4));
      expect(end, DateTime(2026, 11, 5));
      expect(start.hour, 0);
      expect(end.hour, 0);
    });

    test('month range starts on the 1st and ends at next month start', () {
      final now = DateTime(2026, 11, 4);
      final start = startOfMonth(now);
      final end = endOfMonthExclusive(now);

      expect(start, DateTime(2026, 11, 1));
      expect(end, DateTime(2026, 12, 1));
    });
  });
}
