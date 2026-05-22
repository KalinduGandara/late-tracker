import 'attendance_entry.dart';
import 'late_status.dart';

/// Aggregated late-attendance figures for a single month. Computed from the
/// raw [AttendanceEntry] list — never persisted.
class MonthlySummary {
  const MonthlySummary({
    required this.month,
    required this.entries,
    required this.totalLateMinutes,
    required this.lateDays,
    required this.onTimeDays,
    required this.slightlyLateDays,
    required this.veryLateDays,
    required this.monthlyTargetLateMinutes,
  });

  final DateTime month;
  final List<AttendanceEntry> entries;
  final int totalLateMinutes;

  /// Days flagged late (past the grace period).
  final int lateDays;
  final int onTimeDays;
  final int slightlyLateDays;
  final int veryLateDays;
  final int monthlyTargetLateMinutes;

  int get recordedDays => entries.length;

  double get averageLateMinutes =>
      recordedDays == 0 ? 0 : totalLateMinutes / recordedDays;

  /// Fraction of the monthly late budget consumed (0..1+, unclamped).
  double get targetProgress => monthlyTargetLateMinutes == 0
      ? 0
      : totalLateMinutes / monthlyTargetLateMinutes;

  bool get isOverTarget => totalLateMinutes > monthlyTargetLateMinutes;

  /// Builds a summary from [entries] (assumed all within [month]).
  factory MonthlySummary.fromEntries({
    required DateTime month,
    required List<AttendanceEntry> entries,
    required int gracePeriodMinutes,
    required int veryLateThresholdMinutes,
    required int monthlyTargetLateMinutes,
  }) {
    var total = 0;
    var late = 0, onTime = 0, slightly = 0, very = 0;

    for (final e in entries) {
      total += e.lateMinutes;
      final status = LateStatus.fromLateMinutes(
        e.lateMinutes,
        gracePeriodMinutes: gracePeriodMinutes,
        veryLateThresholdMinutes: veryLateThresholdMinutes,
      );
      switch (status) {
        case LateStatus.onTime:
          onTime++;
        case LateStatus.slightlyLate:
          slightly++;
          late++;
        case LateStatus.veryLate:
          very++;
          late++;
        case LateStatus.noEntry:
          break;
      }
    }

    return MonthlySummary(
      month: month,
      entries: entries,
      totalLateMinutes: total,
      lateDays: late,
      onTimeDays: onTime,
      slightlyLateDays: slightly,
      veryLateDays: very,
      monthlyTargetLateMinutes: monthlyTargetLateMinutes,
    );
  }
}
