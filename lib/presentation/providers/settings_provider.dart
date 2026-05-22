import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/notification_service.dart';
import '../../data/models/app_settings.dart';
import '../../data/repositories/settings_repository.dart';
import 'repository_providers.dart';

/// Holds the current [AppSettings] and persists every change immediately.
class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._repository) : super(_repository.load());

  final SettingsRepository _repository;

  Future<void> _update(AppSettings next) async {
    state = next;
    await _repository.save(next);
  }

  Future<void> setShiftStart(int minutes) =>
      _update(state.copyWith(shiftStartMinutes: minutes));

  Future<void> setGracePeriod(int minutes) =>
      _update(state.copyWith(gracePeriodMinutes: minutes));

  Future<void> setVeryLateThreshold(int minutes) =>
      _update(state.copyWith(veryLateThresholdMinutes: minutes));

  Future<void> setWorkingDays(List<int> days) =>
      _update(state.copyWith(workingDays: List<int>.from(days)..sort()));

  Future<void> setMonthlyTarget(int minutes) =>
      _update(state.copyWith(monthlyTargetLateMinutes: minutes));

  Future<void> setUse24HourFormat(bool value) =>
      _update(state.copyWith(use24HourFormat: value));

  Future<void> setThemeMode(int index) =>
      _update(state.copyWith(themeModeIndex: index));

  /// Toggles reminders and (re)schedules / cancels the local notification.
  Future<void> setNotificationsEnabled(bool value) async {
    await _update(state.copyWith(notificationsEnabled: value));
    await _applyReminder();
  }

  Future<void> setReminderTime(int minutes) async {
    await _update(state.copyWith(reminderMinutes: minutes));
    await _applyReminder();
  }

  Future<void> _applyReminder() async {
    final service = NotificationService.instance;
    if (state.notificationsEnabled) {
      await service.requestPermissions();
      await service.scheduleDailyReminder(
        hour: state.reminderMinutes ~/ 60,
        minute: state.reminderMinutes % 60,
      );
    } else {
      await service.cancelDailyReminder();
    }
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier(ref.watch(settingsRepositoryProvider));
});
