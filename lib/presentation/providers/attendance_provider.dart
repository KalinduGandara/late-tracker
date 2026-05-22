import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/date_helpers.dart';
import '../../data/models/attendance_entry.dart';
import '../../data/repositories/attendance_repository.dart';
import 'repository_providers.dart';

const _uuid = Uuid();

/// Owns the in-memory list of [AttendanceEntry] records and keeps the Hive
/// box in sync. The list is always sorted newest-day-first.
class AttendanceNotifier extends StateNotifier<List<AttendanceEntry>> {
  AttendanceNotifier(this._repository) : super(_repository.getAll());

  final AttendanceRepository _repository;

  /// Creates or replaces the entry for [day].
  ///
  /// Only one entry is kept per calendar day: saving again for an existing day
  /// updates that record. [shiftStartMinutes] / [gracePeriodMinutes] are
  /// snapshotted from the live settings by the caller.
  Future<void> upsert({
    required DateTime day,
    required DateTime arrivalTime,
    required int shiftStartMinutes,
    required int gracePeriodMinutes,
    String? note,
  }) async {
    final date = DateHelpers.dateOnly(day);
    final existing = _repository.getByDate(date);
    final now = DateTime.now();

    final entry = existing == null
        ? AttendanceEntry(
            id: _uuid.v4(),
            date: date,
            arrivalTime: arrivalTime,
            shiftStartMinutes: shiftStartMinutes,
            gracePeriodMinutes: gracePeriodMinutes,
            note: note,
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            date: date,
            arrivalTime: arrivalTime,
            shiftStartMinutes: shiftStartMinutes,
            gracePeriodMinutes: gracePeriodMinutes,
            note: note,
            clearNote: note == null,
            updatedAt: now,
          );

    await _repository.save(entry);
    state = _repository.getAll();
  }

  /// Updates an existing entry directly (used by inline edits).
  Future<void> update(AttendanceEntry entry) async {
    await _repository.save(entry);
    state = _repository.getAll();
  }

  Future<void> delete(String id) async {
    await _repository.delete(id);
    state = _repository.getAll();
  }

  /// Reloads from disk — used after a restore / sync.
  void refresh() => state = _repository.getAll();
}

final attendanceProvider =
    StateNotifierProvider<AttendanceNotifier, List<AttendanceEntry>>((ref) {
  return AttendanceNotifier(ref.watch(attendanceRepositoryProvider));
});

/// Today's entry, or null if not yet recorded.
final todayEntryProvider = Provider<AttendanceEntry?>((ref) {
  final entries = ref.watch(attendanceProvider);
  final today = DateHelpers.dateOnly(DateTime.now());
  for (final e in entries) {
    if (DateHelpers.isSameDate(e.date, today)) return e;
  }
  return null;
});

/// The entry for an arbitrary [day], if any.
final entryForDayProvider =
    Provider.family<AttendanceEntry?, DateTime>((ref, day) {
  final entries = ref.watch(attendanceProvider);
  for (final e in entries) {
    if (DateHelpers.isSameDate(e.date, day)) return e;
  }
  return null;
});

/// Currently selected month for the calendar / list / statistics screens.
final selectedMonthProvider = StateProvider<DateTime>((ref) {
  return DateHelpers.monthStart(DateTime.now());
});

/// Entries for the [selectedMonthProvider] month, oldest day first.
final monthlyEntriesProvider = Provider<List<AttendanceEntry>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final entries = ref.watch(attendanceProvider);
  return entries
      .where((e) => DateHelpers.isSameMonth(e.date, month))
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
});
