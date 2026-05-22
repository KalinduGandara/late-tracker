import 'package:intl/intl.dart';

/// Date-only and month helpers. The app normalizes all "day" values to
/// midnight so entries can be matched and grouped reliably.
class DateHelpers {
  DateHelpers._();

  /// Strips the time component, returning midnight of [d].
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// First day (midnight) of the month containing [d].
  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);

  /// Last day (midnight) of the month containing [d].
  static DateTime monthEnd(DateTime d) => DateTime(d.year, d.month + 1, 0);

  static bool isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  /// Stable string key for a calendar day, e.g. `2026-05-22`.
  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String monthLabel(DateTime d) => DateFormat.yMMMM().format(d);
  static String shortMonthLabel(DateTime d) => DateFormat.yMMM().format(d);
  static String weekdayShort(DateTime d) => DateFormat.E().format(d);
  static String dayFull(DateTime d) => DateFormat('EEEE, d MMM yyyy').format(d);
  static String dayCompact(DateTime d) => DateFormat('EEE, d MMM').format(d);

  static const List<String> weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Short weekday name from an ISO weekday index (1 = Monday).
  static String weekdayShortName(int isoWeekday) =>
      ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][isoWeekday - 1];
}
