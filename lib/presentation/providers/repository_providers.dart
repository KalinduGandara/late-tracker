import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/local/hive_service.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/sync/cloud_sync_service.dart';

/// Infrastructure-level providers. Repositories sit on top of the already
/// opened Hive boxes (see `main.dart`).

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(HiveService.instance.entriesBox);
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(HiveService.instance.settingsBox);
});

/// The cloud sync backend. Defaults to a no-op (purely local) implementation.
/// Override this provider in `ProviderScope` to plug in a real backend.
final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return NoopCloudSyncService();
});
