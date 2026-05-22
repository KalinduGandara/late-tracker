import 'package:hive/hive.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/time_utils.dart';

/// A single day's office arrival record.
///
/// The shift start and grace period are *snapshotted* onto each entry so that
/// historical late calculations stay accurate even after the user changes
/// their settings.
class AttendanceEntry {
  AttendanceEntry({
    required this.id,
    required this.date,
    required this.arrivalTime,
    required this.shiftStartMinutes,
    required this.gracePeriodMinutes,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Unique identifier (UUID v4).
  final String id;

  /// The calendar day this entry belongs to, normalized to midnight.
  final DateTime date;

  /// Full timestamp of arrival. Only the time-of-day portion is significant.
  final DateTime arrivalTime;

  /// Shift start as minutes since midnight (snapshot at save time).
  final int shiftStartMinutes;

  /// Grace period in minutes (snapshot at save time).
  final int gracePeriodMinutes;

  /// Optional free-text note (e.g. "traffic", "doctor appointment").
  final String? note;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Arrival expressed as minutes since midnight.
  int get arrivalMinutes => TimeUtils.minutesOfDay(arrivalTime);

  /// Counted late minutes. Arriving before shift start yields 0 — early
  /// arrival is never negative late time.
  int get lateMinutes {
    final diff = arrivalMinutes - shiftStartMinutes;
    return diff > 0 ? diff : 0;
  }

  /// True when the arrival is past the grace period.
  bool get isLate => lateMinutes > gracePeriodMinutes;

  AttendanceEntry copyWith({
    DateTime? date,
    DateTime? arrivalTime,
    int? shiftStartMinutes,
    int? gracePeriodMinutes,
    String? note,
    bool clearNote = false,
    DateTime? updatedAt,
  }) {
    return AttendanceEntry(
      id: id,
      date: date ?? this.date,
      arrivalTime: arrivalTime ?? this.arrivalTime,
      shiftStartMinutes: shiftStartMinutes ?? this.shiftStartMinutes,
      gracePeriodMinutes: gracePeriodMinutes ?? this.gracePeriodMinutes,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  /// JSON form — used by export and the future cloud-sync layer.
  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'arrivalTime': arrivalTime.toIso8601String(),
        'shiftStartMinutes': shiftStartMinutes,
        'gracePeriodMinutes': gracePeriodMinutes,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AttendanceEntry.fromJson(Map<String, dynamic> json) {
    return AttendanceEntry(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      arrivalTime: DateTime.parse(json['arrivalTime'] as String),
      shiftStartMinutes: json['shiftStartMinutes'] as int,
      gracePeriodMinutes: json['gracePeriodMinutes'] as int,
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

/// Hand-written Hive adapter (avoids a build_runner code-gen step).
class AttendanceEntryAdapter extends TypeAdapter<AttendanceEntry> {
  @override
  final int typeId = AppConstants.attendanceEntryTypeId;

  @override
  AttendanceEntry read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return AttendanceEntry(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      arrivalTime: fields[2] as DateTime,
      shiftStartMinutes: fields[3] as int,
      gracePeriodMinutes: fields[4] as int,
      note: fields[5] as String?,
      createdAt: fields[6] as DateTime,
      updatedAt: fields[7] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, AttendanceEntry obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.arrivalTime)
      ..writeByte(3)
      ..write(obj.shiftStartMinutes)
      ..writeByte(4)
      ..write(obj.gracePeriodMinutes)
      ..writeByte(5)
      ..write(obj.note)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceEntryAdapter && typeId == other.typeId;
}
