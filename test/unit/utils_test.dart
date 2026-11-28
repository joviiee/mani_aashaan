import 'package:flutter_test/flutter_test.dart';
import 'package:mani_aashaan/utils/string_extensions.dart';
import 'package:mani_aashaan/utils/time_utils.dart';
import 'package:mani_aashaan/viewmodels/expense_viewmodel.dart';

void main() {
  group('StringCasingExtension Tests (BUG-15)', () {
    test('capitalize() capitalizes the first letter of lowercase strings', () {
      expect('daily'.capitalize(), 'Daily');
      expect('weekly'.capitalize(), 'Weekly');
      expect('monthly'.capitalize(), 'Monthly');
    });

    test('capitalize() handles already capitalized strings', () {
      expect('Hello'.capitalize(), 'Hello');
    });

    test('capitalize() handles single characters', () {
      expect('a'.capitalize(), 'A');
      expect('Z'.capitalize(), 'Z');
    });

    test('capitalize() handles empty string', () {
      expect(''.capitalize(), '');
    });
  });

  group('formatDateRange Tests', () {
    test('formatDateRange returns single date for daily period', () {
      final params = FilterParams(
        start: DateTime(2026, 11, 4),
        end: DateTime(2026, 11, 5),
      );
      final formatted = formatDateRange(params, 'daily');
      expect(formatted, 'Nov 4, 2026');
    });

    test('formatDateRange compacts a same-month weekly range', () {
      final params = FilterParams(
        start: DateTime(2026, 11, 2), // Monday
        end: DateTime(2026, 11, 9),   // Next Monday
      );
      final formatted = formatDateRange(params, 'weekly');
      expect(formatted, 'Nov 2 – 8, 2026');
    });

    test('formatDateRange includes both months for a cross-month week', () {
      final params = FilterParams(
        start: DateTime(2026, 10, 26), // Monday
        end: DateTime(2026, 11, 2),    // Next Monday
      );
      final formatted = formatDateRange(params, 'weekly');
      expect(formatted, 'Oct 26 – Nov 1, 2026');
    });

    test('formatDateRange includes both years for a cross-year week', () {
      final params = FilterParams(
        start: DateTime(2025, 12, 29), // Monday
        end: DateTime(2026, 1, 5),     // Next Monday
      );
      final formatted = formatDateRange(params, 'weekly');
      expect(formatted, 'Dec 29, 2025 – Jan 4, 2026');
    });

    test('formatDateRange returns month and year for monthly period', () {
      final params = FilterParams(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 12, 1),
      );
      final formatted = formatDateRange(params, 'monthly');
      expect(formatted, 'November 2026');
    });

    test('formatDateRange fallback returns start and end dates', () {
      final params = FilterParams(
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 15),
      );
      final formatted = formatDateRange(params, 'custom');
      expect(formatted, 'Jan 1, 2026 – Jan 15, 2026');
    });
  });
}

