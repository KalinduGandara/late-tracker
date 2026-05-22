# Late Tracker ⏰

A personal employee **late-attendance tracking** app built with Flutter for
Android and iOS. Record your daily office arrival, compare it against your
shift start time, and see exactly how much late time you've accumulated this
month.

> Offline-first · Material 3 · Light & dark mode · Local-only storage with a
> cloud-sync seam ready for future expansion.

---

## ✨ Features

- **Quick arrival entry** — date defaults to today, time defaults to *now*;
  both are editable before saving.
- **Automatic late calculation** — daily late duration, monthly total and late
  day count. Arriving before shift start always yields **0** late minutes.
- **Five screens** — Dashboard, Calendar, History, Statistics, Settings.
- **Configurable** — shift start, grace period, "very late" threshold, working
  days, monthly target, 12h/24h format, theme.
- **Status indicators** — green (on time), amber (slightly late), red (very
  late) across every screen.
- **Charts** — daily trend, most-late weekdays, 6-month trend, status
  breakdown.
- **Daily reminder** — optional local notification to mark your arrival.
- **Export** — share a monthly report as **PDF** or **CSV**.
- **Gestures** — swipe a history entry to edit or delete; animated calendar.
- **Cloud-sync architecture** — `CloudSyncService` interface ready for a
  future backend (the shipped build is purely local).

---

## 🧱 Tech stack

| Concern            | Choice                                |
|--------------------|---------------------------------------|
| State management   | **Riverpod** (`flutter_riverpod`)     |
| Local database     | **Hive** (offline-first, key-value)   |
| Charts             | `fl_chart`                            |
| Calendar           | `table_calendar`                      |
| Notifications      | `flutter_local_notifications`         |
| Export             | `pdf`, `printing`, `csv`, `share_plus`|
| Architecture       | Clean-ish layered (core / data / presentation) |

Hive `TypeAdapter`s are **hand-written** — no `build_runner` code-gen step is
required to build the project.

---

## 📁 Folder structure

```
lib/
├── main.dart                     # Entry point — boots Hive + notifications
├── app.dart                      # MaterialApp + theming
├── core/
│   ├── constants/                # App-wide constants & Hive ids
│   ├── theme/                    # Material 3 light/dark themes, colors
│   ├── utils/                    # Date & time helpers
│   └── services/                 # Notifications, PDF/CSV export
├── data/
│   ├── models/                   # AttendanceEntry, AppSettings, summaries
│   ├── datasources/local/        # HiveService (box management)
│   └── repositories/             # Attendance & settings repos + sync seam
└── presentation/
    ├── providers/                # Riverpod providers (state)
    ├── screens/                  # Dashboard, Calendar, List, Stats, Settings
    └── widgets/                  # Reusable UI (cards, badges, selectors)
```

---

## 🚀 Getting started

### Prerequisites
- Flutter **3.22+** (stable channel) with Dart 3.4+
- Android Studio / Xcode for device builds

### 1. Scaffold the native platform folders

This repo ships the Dart source and `pubspec.yaml`. Generate the
`android/` and `ios/` folders (this does **not** overwrite `lib/` or
`pubspec.yaml`):

```bash
cd Late_tracker
flutter create .
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Run

```bash
flutter run            # on a connected device / emulator
```

---

## ⚙️ Platform configuration (for notifications)

After `flutter create .`, apply the following so the daily reminder works.

### Android — `android/app/src/main/AndroidManifest.xml`

Add inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

Add inside `<application>`:

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED"/>
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
    </intent-filter>
</receiver>
```

### Android — `android/app/build.gradle`

`flutter_local_notifications` needs core-library desugaring:

```gradle
android {
    compileOptions {
        coreLibraryDesugaringEnabled true
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }
    defaultConfig {
        minSdkVersion 21      // required by Hive + notifications
    }
}

dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'
}
```

### iOS — `ios/Runner/AppDelegate.swift`

Register the plugin for notifications on iOS 10+:

```swift
if #available(iOS 10.0, *) {
  UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
}
```

Set the iOS deployment target to **12.0+** in `ios/Podfile`
(`platform :ios, '12.0'`) and run `cd ios && pod install`.

---

## 🧮 How "late" is calculated

For each entry the shift start and grace period are **snapshotted at save
time**, so historical totals stay correct even after you change settings.

```
lateMinutes = max(0, arrivalMinutesOfDay - shiftStartMinutes)
```

- Arriving **before** shift start → `0` late minutes.
- `lateMinutes ≤ gracePeriod`            → **On time** (green)
- `gracePeriod < lateMinutes ≤ veryLate` → **Slightly late** (amber)
- `lateMinutes > veryLateThreshold`      → **Very late** (red)

Monthly totals sum `lateMinutes`; "late days" counts days past the grace
period.

---

## ☁️ Enabling cloud sync (future)

The app is offline-first. To add a backend:

1. Implement `CloudSyncService`
   (`lib/data/repositories/sync/cloud_sync_service.dart`).
2. Override `cloudSyncServiceProvider` in `ProviderScope` with your
   implementation.

The UI already surfaces sync state in **Settings → Cloud sync**.

---

## 🏗️ Build release artifacts

```bash
flutter build apk --release        # Android APK
flutter build appbundle --release  # Android App Bundle (Play Store)
flutter build ios --release        # iOS (then archive in Xcode)
```

---

## 📝 License

Provided as-is for personal use. Adapt freely.
