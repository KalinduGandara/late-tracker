import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/export_service.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/datasources/local/hive_service.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/section_header.dart';

/// Screen 5 — all user configuration: shift, grace, working days, target,
/// time format, theme, reminders, export and data reset.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return CustomScrollView(
      slivers: [
        const SliverAppBar(pinned: true, title: Text('Settings')),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          sliver: SliverList.list(
            children: [
              const SectionHeader(title: 'Schedule'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _Tile(
                      icon: Icons.login_rounded,
                      title: 'Shift start time',
                      value: TimeUtils.formatMinutesAsTime(
                        settings.shiftStartMinutes,
                        use24Hour: settings.use24HourFormat,
                      ),
                      onTap: () async {
                        final picked = await _pickTime(
                          context,
                          settings.shiftStartMinutes,
                          settings.use24HourFormat,
                        );
                        if (picked != null) notifier.setShiftStart(picked);
                      },
                    ),
                    const Divider(height: 1),
                    _Tile(
                      icon: Icons.timer_outlined,
                      title: 'Grace period',
                      subtitle: 'Arrivals within this count as on time',
                      value: '${settings.gracePeriodMinutes} min',
                      onTap: () async {
                        final picked = await _pickMinutes(
                          context,
                          'Grace period',
                          settings.gracePeriodMinutes,
                          const [0, 5, 10, 15, 20, 30],
                        );
                        if (picked != null) notifier.setGracePeriod(picked);
                      },
                    ),
                    const Divider(height: 1),
                    _Tile(
                      icon: Icons.warning_amber_rounded,
                      title: '"Very late" threshold',
                      subtitle: 'Lateness at/above this is flagged red',
                      value: '${settings.veryLateThresholdMinutes} min',
                      onTap: () async {
                        final picked = await _pickMinutes(
                          context,
                          'Very late threshold',
                          settings.veryLateThresholdMinutes,
                          const [15, 20, 30, 45, 60, 90],
                        );
                        if (picked != null) {
                          notifier.setVeryLateThreshold(picked);
                        }
                      },
                    ),
                    const Divider(height: 1),
                    _Tile(
                      icon: Icons.flag_outlined,
                      title: 'Monthly late target',
                      subtitle: 'Budget used for progress indicators',
                      value: TimeUtils.formatDuration(
                          settings.monthlyTargetLateMinutes),
                      onTap: () async {
                        final picked = await _pickMinutes(
                          context,
                          'Monthly late target',
                          settings.monthlyTargetLateMinutes,
                          const [60, 90, 120, 180, 240, 300],
                        );
                        if (picked != null) notifier.setMonthlyTarget(picked);
                      },
                    ),
                    const Divider(height: 1),
                    _Tile(
                      icon: Icons.calendar_view_week_rounded,
                      title: 'Working days',
                      value: '${settings.workingDays.length} days',
                      onTap: () => _editWorkingDays(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Appearance'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.brightness_6_rounded),
                      title: const Text('Theme'),
                      subtitle: Text(_themeLabel(settings.themeModeIndex)),
                      trailing: SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 0, icon: Icon(Icons.brightness_auto_rounded)),
                          ButtonSegment(value: 1, icon: Icon(Icons.light_mode_rounded)),
                          ButtonSegment(value: 2, icon: Icon(Icons.dark_mode_rounded)),
                        ],
                        selected: {settings.themeModeIndex},
                        onSelectionChanged: (s) =>
                            notifier.setThemeMode(s.first),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.schedule_rounded),
                      title: const Text('24-hour time format'),
                      value: settings.use24HourFormat,
                      onChanged: notifier.setUse24HourFormat,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Reminders'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_rounded),
                      title: const Text('Daily reminder'),
                      subtitle: const Text('Notify me to mark my arrival'),
                      value: settings.notificationsEnabled,
                      onChanged: notifier.setNotificationsEnabled,
                    ),
                    if (settings.notificationsEnabled) ...[
                      const Divider(height: 1),
                      _Tile(
                        icon: Icons.alarm_rounded,
                        title: 'Reminder time',
                        value: TimeUtils.formatMinutesAsTime(
                          settings.reminderMinutes,
                          use24Hour: settings.use24HourFormat,
                        ),
                        onTap: () async {
                          final picked = await _pickTime(
                            context,
                            settings.reminderMinutes,
                            settings.use24HourFormat,
                          );
                          if (picked != null) {
                            notifier.setReminderTime(picked);
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Data'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _Tile(
                      icon: Icons.picture_as_pdf_rounded,
                      title: 'Export this month as PDF',
                      onTap: () => _export(context, ref, pdf: true),
                    ),
                    const Divider(height: 1),
                    _Tile(
                      icon: Icons.table_chart_rounded,
                      title: 'Export this month as CSV',
                      onTap: () => _export(context, ref, pdf: false),
                    ),
                    const Divider(height: 1),
                    _CloudSyncTile(),
                    const Divider(height: 1),
                    _Tile(
                      icon: Icons.delete_forever_rounded,
                      title: 'Reset all data',
                      destructive: true,
                      onTap: () => _confirmReset(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  '${AppConstants.appName} · v1.0.0',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _themeLabel(int i) =>
      switch (i) { 1 => 'Light', 2 => 'Dark', _ => 'Follow system' };

  Future<int?> _pickTime(
    BuildContext context,
    int currentMinutes,
    bool use24,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeUtils.timeOfDayFromMinutes(currentMinutes),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(alwaysUse24HourFormat: use24),
        child: child!,
      ),
    );
    return picked == null ? null : TimeUtils.minutesFromTimeOfDay(picked);
  }

  Future<int?> _pickMinutes(
    BuildContext context,
    String title,
    int current,
    List<int> options,
  ) {
    return showDialog<int>(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text(title),
        children: [
          RadioGroup<int>(
            groupValue: current,
            onChanged: (v) => Navigator.pop(context, v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final opt in options)
                  RadioListTile<int>(
                    value: opt,
                    title: Text(
                      opt >= 60
                          ? TimeUtils.formatDuration(opt)
                          : '$opt minutes',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editWorkingDays(BuildContext context, WidgetRef ref) async {
    final current = {...ref.read(settingsProvider).workingDays};
    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Working days'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var d = 1; d <= 7; d++)
                CheckboxListTile(
                  dense: true,
                  value: current.contains(d),
                  title: Text(DateHelpers.weekdayNames[d - 1]),
                  onChanged: (v) => setState(() {
                    v == true ? current.add(d) : current.remove(d);
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                ref
                    .read(settingsProvider.notifier)
                    .setWorkingDays(current.toList());
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref, {
    required bool pdf,
  }) async {
    final summary = ref.read(currentMonthSummaryProvider);
    final settings = ref.read(settingsProvider);
    final messenger = ScaffoldMessenger.of(context);

    if (summary.recordedDays == 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nothing to export this month yet.')),
      );
      return;
    }
    try {
      if (pdf) {
        await ExportService.instance.exportMonthlyPdf(summary, settings);
      } else {
        await ExportService.instance.exportMonthlyCsv(summary, settings);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This permanently deletes every recorded arrival and restores '
          'default settings. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await HiveService.instance.clearAll();
      ref.read(attendanceProvider.notifier).refresh();
      ref.invalidate(settingsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All data reset')),
        );
      }
    }
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = destructive ? theme.colorScheme.error : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(
              value!,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ],
      ),
      onTap: onTap,
    );
  }
}

class _CloudSyncTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(cloudSyncServiceProvider);
    return ListTile(
      leading: const Icon(Icons.cloud_sync_rounded),
      title: const Text('Cloud sync'),
      subtitle: Text(
        sync.isEnabled ? 'Connected' : 'Not configured (local-only build)',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Cloud sync'),
            content: const Text(
              'This build stores all data locally on your device.\n\n'
              'Cloud sync is architecturally ready: implement the '
              'CloudSyncService interface and override cloudSyncServiceProvider '
              'to enable backup and multi-device sync.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it'),
              ),
            ],
          ),
        );
      },
    );
  }
}
