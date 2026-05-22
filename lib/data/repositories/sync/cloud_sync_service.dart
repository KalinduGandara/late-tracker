import '../../models/attendance_entry.dart';

/// Outcome of a sync attempt.
class SyncResult {
  const SyncResult({
    required this.success,
    this.pushedCount = 0,
    this.pulledCount = 0,
    this.message,
  });

  final bool success;
  final int pushedCount;
  final int pulledCount;
  final String? message;

  factory SyncResult.disabled() => const SyncResult(
        success: false,
        message: 'Cloud sync is not enabled.',
      );
}

/// Contract for an optional cloud backend.
///
/// The app is **offline-first**: everything works without a network. This
/// interface is the seam where a future backend (Firebase, Supabase, a custom
/// REST API, …) plugs in. To enable sync, implement this interface and swap
/// [NoopCloudSyncService] for the real one in `cloud_sync_provider`.
///
/// A real implementation is expected to:
///  * authenticate the user,
///  * push locally-changed entries (last-write-wins on `updatedAt`),
///  * pull remote changes and merge them into the local Hive box,
///  * expose connection / auth state to the UI.
abstract interface class CloudSyncService {
  /// Whether a backend is configured and the user is signed in.
  bool get isEnabled;

  /// Timestamp of the last successful sync, if any.
  DateTime? get lastSyncedAt;

  /// Pushes local changes and pulls remote ones in a single pass.
  Future<SyncResult> sync(List<AttendanceEntry> localEntries);

  /// Uploads a full snapshot (e.g. first-time backup).
  Future<SyncResult> backup(List<AttendanceEntry> localEntries);

  /// Downloads the remote snapshot for a fresh device.
  Future<List<AttendanceEntry>> restore();
}

/// Default no-op implementation. Keeps the rest of the app sync-aware while
/// shipping a purely local build.
class NoopCloudSyncService implements CloudSyncService {
  @override
  bool get isEnabled => false;

  @override
  DateTime? get lastSyncedAt => null;

  @override
  Future<SyncResult> sync(List<AttendanceEntry> localEntries) async =>
      SyncResult.disabled();

  @override
  Future<SyncResult> backup(List<AttendanceEntry> localEntries) async =>
      SyncResult.disabled();

  @override
  Future<List<AttendanceEntry>> restore() async => const [];
}
