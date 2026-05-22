import 'package:hive/hive.dart';

import '../../core/utils/date_helpers.dart';
import '../models/attendance_entry.dart';

/// Data-access layer for [AttendanceEntry] records, backed by a Hive box
/// keyed by entry id. All reads are synchronous (Hive keeps boxes in memory);
/// writes are async because they flush to disk.
class AttendanceRepository {
  AttendanceRepository(this._box);

  final Box<AttendanceEntry> _box;

  /// Every entry, newest day first.
  List<AttendanceEntry> getAll() {
    final list = _box.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// The entry recorded for [day], or null. Only one entry per day is allowed.
  AttendanceEntry? getByDate(DateTime day) {
    for (final e in _box.values) {
      if (DateHelpers.isSameDate(e.date, day)) return e;
    }
    return null;
  }

  List<AttendanceEntry> getForMonth(DateTime month) {
    return _box.values
        .where((e) => DateHelpers.isSameMonth(e.date, month))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  Future<void> save(AttendanceEntry entry) => _box.put(entry.id, entry);

  Future<void> delete(String id) => _box.delete(id);

  Future<void> clear() => _box.clear();
}
