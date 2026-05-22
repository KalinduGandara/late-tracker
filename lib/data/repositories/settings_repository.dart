import 'package:hive/hive.dart';

import '../../core/constants/app_constants.dart';
import '../models/app_settings.dart';

/// Loads and persists the single [AppSettings] record.
class SettingsRepository {
  SettingsRepository(this._box);

  final Box<AppSettings> _box;

  /// Returns the stored settings, or sensible defaults on first launch.
  AppSettings load() {
    return _box.get(AppConstants.settingsKey) ?? AppSettings();
  }

  Future<void> save(AppSettings settings) =>
      _box.put(AppConstants.settingsKey, settings);
}
