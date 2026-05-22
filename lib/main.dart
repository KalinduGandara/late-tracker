import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/notification_service.dart';
import 'data/datasources/local/hive_service.dart';
import 'data/repositories/settings_repository.dart';

/// Application entry point.
///
/// Boots local storage and notifications *before* the UI so that providers
/// can read from Hive synchronously. The app is offline-first — nothing here
/// touches the network.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Open Hive boxes and register adapters.
  await HiveService.instance.init();

  // Prepare local notifications and (re)arm the daily reminder if enabled.
  await NotificationService.instance.init();
  final settings =
      SettingsRepository(HiveService.instance.settingsBox).load();
  if (settings.notificationsEnabled) {
    await NotificationService.instance.scheduleDailyReminder(
      hour: settings.reminderMinutes ~/ 60,
      minute: settings.reminderMinutes % 60,
    );
  }

  runApp(const ProviderScope(child: LateTrackerApp()));
}
