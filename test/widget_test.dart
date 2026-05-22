// Unit tests for Late Tracker's core late-attendance calculations.
//
// These cover the domain logic (entry late minutes, status thresholds and
// monthly aggregation) without needing Hive or a rendered widget tree.

import 'package:flutter_test/flutter_test.dart';
import 'package:late_tracker/data/models/attendance_entry.dart';
import 'package:late_tracker/data/models/late_status.dart';
import 'package:late_tracker/data/models/monthly_summary.dart';

AttendanceEntry _entry(DateTime date, int arrivalHour, int arrivalMinute) {
  final now = DateTime.now();
  return AttendanceEntry(
    id: '${date.toIso8601String()}',
    date: DateTime(date.year, date.month, date.day),
    arrivalTime:
        DateTime(date.year, date.month, date.day, arrivalHour, arrivalMinute),
    shiftStartMinutes: 9 * 60, // 09:00
    gracePeriodMinutes: 5,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('AttendanceEntry.lateMinutes', () {
    test('arriving before shift start yields zero late minutes', () {
      expect(_entry(DateTime(2026, 5, 1), 8, 30).lateMinutes, 0);
    });

    test('arriving exactly at shift start yields zero', () {
      expect(_entry(DateTime(2026, 5, 1), 9, 0).lateMinutes, 0);
    });

    test('arriving after shift start counts the difference', () {
      expect(_entry(DateTime(2026, 5, 1), 9, 25).lateMinutes, 25);
      expect(_entry(DateTime(2026, 5, 1), 10, 15).lateMinutes, 75);
    });
  });

  group('LateStatus.fromLateMinutes', () {
    test('within grace period is on time', () {
      final status = LateStatus.fromLateMinutes(
        4,
        gracePeriodMinutes: 5,
        veryLateThresholdMinutes: 30,
      );
      expect(status, LateStatus.onTime);
    });

    test('past grace but below threshold is slightly late', () {
      final status = LateStatus.fromLateMinutes(
        20,
        gracePeriodMinutes: 5,
        veryLateThresholdMinutes: 30,
      );
      expect(status, LateStatus.slightlyLate);
    });

    test('at or beyond threshold is very late', () {
      final status = LateStatus.fromLateMinutes(
        45,
        gracePeriodMinutes: 5,
        veryLateThresholdMinutes: 30,
      );
      expect(status, LateStatus.veryLate);
    });
  });

  group('MonthlySummary.fromEntries', () {
    test('aggregates totals and per-status day counts', () {
      final entries = [
        _entry(DateTime(2026, 5, 1), 8, 55), // on time (0)
        _entry(DateTime(2026, 5, 2), 9, 20), // slightly late (20)
        _entry(DateTime(2026, 5, 3), 10, 0), // very late (60)
      ];

      final summary = MonthlySummary.fromEntries(
        month: DateTime(2026, 5),
        entries: entries,
        gracePeriodMinutes: 5,
        veryLateThresholdMinutes: 30,
        monthlyTargetLateMinutes: 120,
      );

      expect(summary.totalLateMinutes, 80);
      expect(summary.recordedDays, 3);
      expect(summary.onTimeDays, 1);
      expect(summary.slightlyLateDays, 1);
      expect(summary.veryLateDays, 1);
      expect(summary.lateDays, 2);
      expect(summary.isOverTarget, isFalse);
    });

    test('flags going over the monthly target', () {
      final summary = MonthlySummary.fromEntries(
        month: DateTime(2026, 5),
        entries: [_entry(DateTime(2026, 5, 1), 12, 0)], // 180 late
        gracePeriodMinutes: 5,
        veryLateThresholdMinutes: 30,
        monthlyTargetLateMinutes: 120,
      );
      expect(summary.totalLateMinutes, 180);
      expect(summary.isOverTarget, isTrue);
    });
  });
}
