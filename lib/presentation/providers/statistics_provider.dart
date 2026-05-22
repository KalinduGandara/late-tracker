import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_helpers.dart';
import '../../data/models/attendance_entry.dart';
import '../../data/models/monthly_summary.dart';
import 'attendance_provider.dart';
import 'settings_provider.dart';

/// Aggregated summary for the currently selected month.
final monthlySummaryProvider = Provider<MonthlySummary>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final entries = ref.watch(monthlyEntriesProvider);
  final settings = ref.watch(settingsProvider);

  return MonthlySummary.fromEntries(
    month: month,
    entries: entries,
    gracePeriodMinutes: settings.gracePeriodMinutes,
    veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
    monthlyTargetLateMinutes: settings.monthlyTargetLateMinutes,
  );
});

/// Summary for the *actual* current month — independent of the month the
/// user may have navigated to elsewhere. Used by the dashboard.
final currentMonthSummaryProvider = Provider<MonthlySummary>((ref) {
  final all = ref.watch(attendanceProvider);
  final settings = ref.watch(settingsProvider);
  final month = DateHelpers.monthStart(DateTime.now());
  final entries = all
      .where((e) => DateHelpers.isSameMonth(e.date, month))
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  return MonthlySummary.fromEntries(
    month: month,
    entries: entries,
    gracePeriodMinutes: settings.gracePeriodMinutes,
    veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
    monthlyTargetLateMinutes: settings.monthlyTargetLateMinutes,
  );
});

/// Per-weekday average late minutes for the selected month. Index 0 = Monday.
final lateByWeekdayProvider = Provider<List<double>>((ref) {
  final entries = ref.watch(monthlyEntriesProvider);
  final totals = List<int>.filled(7, 0);
  final counts = List<int>.filled(7, 0);

  for (final e in entries) {
    final idx = e.date.weekday - 1; // 1..7 -> 0..6
    totals[idx] += e.lateMinutes;
    counts[idx]++;
  }

  return List<double>.generate(
    7,
    (i) => counts[i] == 0 ? 0 : totals[i] / counts[i],
  );
});

/// A point on the "late trend" chart: one bar per recorded day of the month.
class DailyLatePoint {
  const DailyLatePoint({required this.day, required this.lateMinutes});
  final int day;
  final int lateMinutes;
}

final dailyLateTrendProvider = Provider<List<DailyLatePoint>>((ref) {
  final entries = ref.watch(monthlyEntriesProvider);
  return [
    for (final e in entries)
      DailyLatePoint(day: e.date.day, lateMinutes: e.lateMinutes),
  ];
});

/// Last-six-months total late minutes, oldest first — for the trend chart.
class MonthlyTrendPoint {
  const MonthlyTrendPoint({required this.month, required this.lateMinutes});
  final DateTime month;
  final int lateMinutes;
}

final sixMonthTrendProvider = Provider<List<MonthlyTrendPoint>>((ref) {
  final all = ref.watch(attendanceProvider);
  final now = DateTime.now();
  final points = <MonthlyTrendPoint>[];

  for (var i = 5; i >= 0; i--) {
    final month = DateTime(now.year, now.month - i);
    final total = all
        .where((AttendanceEntry e) => DateHelpers.isSameMonth(e.date, month))
        .fold<int>(0, (sum, e) => sum + e.lateMinutes);
    points.add(MonthlyTrendPoint(month: month, lateMinutes: total));
  }
  return points;
});
