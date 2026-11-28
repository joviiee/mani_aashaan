import 'package:intl/intl.dart';
import '../viewmodels/expense_viewmodel.dart'; // For FilterParams
import 'date_ranges.dart';

String formatDateRange(FilterParams params, String period) {
  final dateFormatter = DateFormat('MMM d, yyyy');

  if (period == 'daily') {
    return dateFormatter.format(params.start);
  } else if (period == 'weekly') {
    // `params.end` is exclusive (next Monday), so the week's last day is the
    // day before it. Avoid repeating the year (and month when possible) to
    // keep the label compact on phone screens.
    final start = params.start;
    final end = addCalendarDays(params.end, -1);

    if (start.year != end.year) {
      return '${dateFormatter.format(start)} – ${dateFormatter.format(end)}';
    }
    if (start.month != end.month) {
      return '${DateFormat('MMM d').format(start)} – '
          '${DateFormat('MMM d, yyyy').format(end)}';
    }
    return '${DateFormat('MMM d').format(start)} – '
        '${DateFormat('d, yyyy').format(end)}';
  } else if (period == 'monthly') {
    final monthFormatter = DateFormat('MMMM yyyy');
    return monthFormatter.format(params.start);
  } else {
    // fallback
    final startStr = dateFormatter.format(params.start);
    final endStr = dateFormatter.format(params.end);
    return '$startStr – $endStr';
  }
}
