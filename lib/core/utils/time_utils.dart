import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Conversions and formatting for "minutes since midnight" values and
/// arrival times. Centralized so 12h/24h formatting stays consistent.
class TimeUtils {
  TimeUtils._();

  /// Minutes elapsed since midnight for [d] (0-1439).
  static int minutesOfDay(DateTime d) => d.hour * 60 + d.minute;

  static TimeOfDay timeOfDayFromMinutes(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  static int minutesFromTimeOfDay(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Formats a clock time honoring the user's 12h/24h preference.
  static String formatTime(DateTime time, {required bool use24Hour}) {
    final pattern = use24Hour ? 'HH:mm' : 'h:mm a';
    return DateFormat(pattern).format(time);
  }

  /// Formats a "minutes since midnight" value as a clock time.
  static String formatMinutesAsTime(int minutes, {required bool use24Hour}) {
    final t = DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60);
    return formatTime(t, use24Hour: use24Hour);
  }

  /// Human friendly duration, e.g. `0m`, `25m`, `1h 05m`, `12h`.
  static String formatDuration(int totalMinutes) {
    if (totalMinutes <= 0) return '0m';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  /// Compact duration for dense UI (calendar cells), e.g. `+25m`, `+1h`.
  static String formatDurationCompact(int totalMinutes) {
    if (totalMinutes <= 0) return '';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '+${m}m';
    if (m == 0) return '+${h}h';
    return '+${h}h${m}m';
  }
}
