// Pure calendar-date helpers.
//
// These deliberately avoid `DateTime.add(const Duration(days: ...))` for
// calendar arithmetic. Adding a Duration is an *absolute* amount of time, so
// across a daylight-saving transition it can land on 23:00 of the same day or
// 01:00 of the next day. Rebuilding the DateTime from its calendar components
// keeps every range aligned to local midnight.

DateTime startOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// Returns local midnight [days] calendar days after [date].
///
/// The DateTime constructor normalises overflowing values, so this also works
/// across month and year boundaries and across DST changes.
DateTime addCalendarDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

DateTime startOfWeek(DateTime date) {
  final day = startOfDay(date);
  return addCalendarDays(day, -(day.weekday - 1)); // Monday
}

DateTime endOfWeek(DateTime date) => addCalendarDays(startOfWeek(date), 7);

DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month, 1);

DateTime endOfMonthExclusive(DateTime date) =>
    DateTime(date.year, date.month + 1, 1);
