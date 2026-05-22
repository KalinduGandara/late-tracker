import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../core/constants/app_constants.dart';

/// User-configurable application settings, persisted as a single Hive record.
class AppSettings {
  AppSettings({
    this.shiftStartMinutes = AppConstants.defaultShiftStartMinutes,
    this.gracePeriodMinutes = AppConstants.defaultGracePeriodMinutes,
    this.veryLateThresholdMinutes =
        AppConstants.defaultVeryLateThresholdMinutes,
    this.workingDays = AppConstants.defaultWorkingDays,
    this.monthlyTargetLateMinutes =
        AppConstants.defaultMonthlyTargetLateMinutes,
    this.use24HourFormat = false,
    this.themeModeIndex = 0,
    this.notificationsEnabled = true,
    this.reminderMinutes = AppConstants.defaultReminderMinutes,
  });

  /// Shift start as minutes since midnight.
  final int shiftStartMinutes;

  /// Grace window in minutes — arrivals within it count as on time.
  final int gracePeriodMinutes;

  /// Late minutes at/above which an arrival is flagged "very late".
  final int veryLateThresholdMinutes;

  /// ISO weekdays considered working days (1 = Monday … 7 = Sunday).
  final List<int> workingDays;

  /// Monthly late-minutes budget used for progress indicators.
  final int monthlyTargetLateMinutes;

  final bool use24HourFormat;

  /// Index into [ThemeMode.values] (0 system, 1 light, 2 dark).
  final int themeModeIndex;

  final bool notificationsEnabled;

  /// Daily reminder time as minutes since midnight.
  final int reminderMinutes;

  ThemeMode get themeMode => ThemeMode.values[themeModeIndex];

  AppSettings copyWith({
    int? shiftStartMinutes,
    int? gracePeriodMinutes,
    int? veryLateThresholdMinutes,
    List<int>? workingDays,
    int? monthlyTargetLateMinutes,
    bool? use24HourFormat,
    int? themeModeIndex,
    bool? notificationsEnabled,
    int? reminderMinutes,
  }) {
    return AppSettings(
      shiftStartMinutes: shiftStartMinutes ?? this.shiftStartMinutes,
      gracePeriodMinutes: gracePeriodMinutes ?? this.gracePeriodMinutes,
      veryLateThresholdMinutes:
          veryLateThresholdMinutes ?? this.veryLateThresholdMinutes,
      workingDays: workingDays ?? this.workingDays,
      monthlyTargetLateMinutes:
          monthlyTargetLateMinutes ?? this.monthlyTargetLateMinutes,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      themeModeIndex: themeModeIndex ?? this.themeModeIndex,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'shiftStartMinutes': shiftStartMinutes,
        'gracePeriodMinutes': gracePeriodMinutes,
        'veryLateThresholdMinutes': veryLateThresholdMinutes,
        'workingDays': workingDays,
        'monthlyTargetLateMinutes': monthlyTargetLateMinutes,
        'use24HourFormat': use24HourFormat,
        'themeModeIndex': themeModeIndex,
        'notificationsEnabled': notificationsEnabled,
        'reminderMinutes': reminderMinutes,
      };
}

/// Hand-written Hive adapter for [AppSettings].
class AppSettingsAdapter extends TypeAdapter<AppSettings> {
  @override
  final int typeId = AppConstants.appSettingsTypeId;

  @override
  AppSettings read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return AppSettings(
      shiftStartMinutes: fields[0] as int,
      gracePeriodMinutes: fields[1] as int,
      veryLateThresholdMinutes: fields[2] as int,
      workingDays: (fields[3] as List).cast<int>(),
      monthlyTargetLateMinutes: fields[4] as int,
      use24HourFormat: fields[5] as bool,
      themeModeIndex: fields[6] as int,
      notificationsEnabled: fields[7] as bool,
      reminderMinutes: fields[8] as int,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettings obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.shiftStartMinutes)
      ..writeByte(1)
      ..write(obj.gracePeriodMinutes)
      ..writeByte(2)
      ..write(obj.veryLateThresholdMinutes)
      ..writeByte(3)
      ..write(obj.workingDays)
      ..writeByte(4)
      ..write(obj.monthlyTargetLateMinutes)
      ..writeByte(5)
      ..write(obj.use24HourFormat)
      ..writeByte(6)
      ..write(obj.themeModeIndex)
      ..writeByte(7)
      ..write(obj.notificationsEnabled)
      ..writeByte(8)
      ..write(obj.reminderMinutes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettingsAdapter && typeId == other.typeId;
}
