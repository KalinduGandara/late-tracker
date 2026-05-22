/// App-wide constant values and Hive identifiers.
class AppConstants {
  AppConstants._();

  static const String appName = 'Late Tracker';

  // Hive boxes
  static const String entriesBoxName = 'attendance_entries';
  static const String settingsBoxName = 'app_settings';
  static const String settingsKey = 'settings';

  // Hive type ids
  static const int attendanceEntryTypeId = 0;
  static const int appSettingsTypeId = 1;

  // Notification
  static const int dailyReminderNotificationId = 1001;
  static const String notificationChannelId = 'late_tracker_reminders';
  static const String notificationChannelName = 'Daily Reminders';
  static const String notificationChannelDesc =
      'Reminders to mark your daily office arrival.';

  // Defaults
  static const int defaultShiftStartMinutes = 9 * 60; // 09:00
  static const int defaultGracePeriodMinutes = 5;
  static const int defaultVeryLateThresholdMinutes = 30;
  static const int defaultMonthlyTargetLateMinutes = 120; // 2h
  static const int defaultReminderMinutes = 8 * 60 + 30; // 08:30
  static const List<int> defaultWorkingDays = [1, 2, 3, 4, 5]; // Mon-Fri

  // UI
  static const double cardRadius = 20;
  static const double pagePadding = 16;
  static const Duration animationDuration = Duration(milliseconds: 350);
}
