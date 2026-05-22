import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/attendance_entry.dart';
import '../../../data/models/late_status.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/status_badge.dart';

/// Opens the add / edit arrival sheet.
///
/// [initialDate] preselects a day (defaults to today). If an entry already
/// exists for the resolved day it is loaded for editing.
Future<void> showAddEditEntrySheet(
  BuildContext context, {
  DateTime? initialDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _EntrySheet(initialDate: initialDate),
  );
}

class _EntrySheet extends ConsumerStatefulWidget {
  const _EntrySheet({this.initialDate});

  final DateTime? initialDate;

  @override
  ConsumerState<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends ConsumerState<_EntrySheet> {
  late DateTime _date;
  late TimeOfDay _arrival;
  final _noteController = TextEditingController();
  AttendanceEntry? _existing;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Default selected date is the current date; default time is "now".
    _date = DateHelpers.dateOnly(widget.initialDate ?? now);
    _arrival = TimeOfDay.fromDateTime(now);
    _loadExisting();
  }

  void _loadExisting() {
    final entry = ref.read(entryForDayProvider(_date));
    _existing = entry;
    if (entry != null) {
      _arrival = TimeOfDay.fromDateTime(entry.arrivalTime);
      _noteController.text = entry.note ?? '';
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() {
        _date = DateHelpers.dateOnly(picked);
        _noteController.clear();
        _loadExisting();
      });
    }
  }

  Future<void> _pickTime() async {
    final settings = ref.read(settingsProvider);
    final picked = await showTimePicker(
      context: context,
      initialTime: _arrival,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          alwaysUse24HourFormat: settings.use24HourFormat,
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _arrival = picked);
  }

  int get _lateMinutes {
    final settings = ref.read(settingsProvider);
    final arrivalMinutes = TimeUtils.minutesFromTimeOfDay(_arrival);
    final diff = arrivalMinutes - settings.shiftStartMinutes;
    return diff > 0 ? diff : 0;
  }

  Future<void> _save() async {
    final settings = ref.read(settingsProvider);
    final arrivalDateTime = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _arrival.hour,
      _arrival.minute,
    );
    final note = _noteController.text.trim();

    await ref.read(attendanceProvider.notifier).upsert(
          day: _date,
          arrivalTime: arrivalDateTime,
          shiftStartMinutes: settings.shiftStartMinutes,
          gracePeriodMinutes: settings.gracePeriodMinutes,
          note: note.isEmpty ? null : note,
        );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_existing == null ? 'Arrival saved' : 'Entry updated')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final lateMinutes = _lateMinutes;
    final status = LateStatus.fromLateMinutes(
      lateMinutes,
      gracePeriodMinutes: settings.gracePeriodMinutes,
      veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _existing == null ? 'Add arrival' : 'Edit arrival',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Shift starts at '
            '${TimeUtils.formatMinutesAsTime(settings.shiftStartMinutes, use24Hour: settings.use24HourFormat)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _PickerField(
                  icon: Icons.calendar_today_rounded,
                  label: 'Date',
                  value: DateHelpers.dayCompact(_date),
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PickerField(
                  icon: Icons.access_time_rounded,
                  label: 'Arrival time',
                  value: TimeUtils.formatMinutesAsTime(
                    TimeUtils.minutesFromTimeOfDay(_arrival),
                    use24Hour: settings.use24HourFormat,
                  ),
                  onTap: _pickTime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: status.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(status.icon, color: status.color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lateMinutes > 0
                        ? '${TimeUtils.formatDuration(lateMinutes)} late'
                        : 'On time — no late minutes',
                    style: TextStyle(
                      color: status.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                StatusBadge(status: status, compact: true),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'e.g. traffic, appointment…',
              prefixIcon: Icon(Icons.edit_note_rounded),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(_existing == null ? 'Save arrival' : 'Update entry'),
          ),
        ],
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color:
              theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
