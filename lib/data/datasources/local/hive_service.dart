import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../models/app_settings.dart';
import '../../models/attendance_entry.dart';

/// Owns Hive initialization and keeps the opened boxes available app-wide.
///
/// This is the single local persistence entry point; repositories read and
/// write through the boxes exposed here.
class HiveService {
  HiveService._();

  static final HiveService instance = HiveService._();

  late final Box<AttendanceEntry> entriesBox;
  late final Box<AppSettings> settingsBox;

  bool _initialized = false;

  /// Registers adapters and opens every box. Call once during app start-up
  /// before any repository is used.
  Future<void> init() async {
    if (_initialized) return;

    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(AppConstants.attendanceEntryTypeId)) {
      Hive.registerAdapter(AttendanceEntryAdapter());
    }
    if (!Hive.isAdapterRegistered(AppConstants.appSettingsTypeId)) {
      Hive.registerAdapter(AppSettingsAdapter());
    }

    entriesBox = await Hive.openBox<AttendanceEntry>(
      AppConstants.entriesBoxName,
    );
    settingsBox = await Hive.openBox<AppSettings>(
      AppConstants.settingsBoxName,
    );

    _initialized = true;
  }

  /// Wipes all stored data — used by "reset" in settings.
  Future<void> clearAll() async {
    await entriesBox.clear();
    await settingsBox.clear();
  }
}
