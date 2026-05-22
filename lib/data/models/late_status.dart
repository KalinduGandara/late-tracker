import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Classification of an arrival relative to the configured shift start.
enum LateStatus {
  /// Within (or before) the grace period — counts as on time.
  onTime,

  /// Past grace but below the "very late" threshold.
  slightlyLate,

  /// At or beyond the "very late" threshold.
  veryLate,

  /// No entry recorded for the day.
  noEntry;

  String get label => switch (this) {
        LateStatus.onTime => 'On time',
        LateStatus.slightlyLate => 'Slightly late',
        LateStatus.veryLate => 'Very late',
        LateStatus.noEntry => 'No entry',
      };

  Color get color => switch (this) {
        LateStatus.onTime => AppColors.onTime,
        LateStatus.slightlyLate => AppColors.slightlyLate,
        LateStatus.veryLate => AppColors.veryLate,
        LateStatus.noEntry => AppColors.noEntry,
      };

  Color get background => switch (this) {
        LateStatus.onTime => AppColors.onTimeBg,
        LateStatus.slightlyLate => AppColors.slightlyLateBg,
        LateStatus.veryLate => AppColors.veryLateBg,
        LateStatus.noEntry => const Color(0x1A94A3B8),
      };

  IconData get icon => switch (this) {
        LateStatus.onTime => Icons.check_circle_rounded,
        LateStatus.slightlyLate => Icons.access_time_rounded,
        LateStatus.veryLate => Icons.warning_rounded,
        LateStatus.noEntry => Icons.remove_circle_outline_rounded,
      };

  /// Derives a status from a counted [lateMinutes] value.
  static LateStatus fromLateMinutes(
    int lateMinutes, {
    required int gracePeriodMinutes,
    required int veryLateThresholdMinutes,
  }) {
    if (lateMinutes <= gracePeriodMinutes) return LateStatus.onTime;
    if (lateMinutes <= veryLateThresholdMinutes) return LateStatus.slightlyLate;
    return LateStatus.veryLate;
  }
}
