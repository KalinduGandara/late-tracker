import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/attendance_entry.dart';
import '../../../data/models/late_status.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/status_badge.dart';
import '../entry/add_edit_entry_sheet.dart';

/// Screen 2 — a monthly calendar where each day shows its arrival status.
/// Tapping a day opens the add / edit sheet for that date.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateHelpers.dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final entries = ref.watch(attendanceProvider);
    final selectedEntry = ref.watch(entryForDayProvider(_selectedDay));

    LateStatus statusFor(AttendanceEntry e) => LateStatus.fromLateMinutes(
          e.lateMinutes,
          gracePeriodMinutes: settings.gracePeriodMinutes,
          veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
        );

    AttendanceEntry? entryOn(DateTime day) {
      for (final e in entries) {
        if (DateHelpers.isSameDate(e.date, day)) return e;
      }
      return null;
    }

    return CustomScrollView(
      slivers: [
        const SliverAppBar(pinned: true, title: Text('Calendar')),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          sliver: SliverList.list(
            children: [
              AppCard(
                padding: const EdgeInsets.all(8),
                child: TableCalendar<AttendanceEntry>(
                  firstDay: DateTime(2020),
                  lastDay: DateTime.now().add(const Duration(days: 1)),
                  focusedDay: _focusedDay,
                  currentDay: DateHelpers.dateOnly(DateTime.now()),
                  selectedDayPredicate: (d) =>
                      DateHelpers.isSameDate(d, _selectedDay),
                  calendarFormat: CalendarFormat.month,
                  availableGestures: AvailableGestures.horizontalSwipe,
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                  ),
                  pageAnimationDuration:
                      const Duration(milliseconds: 350),
                  pageAnimationCurve: Curves.easeOutCubic,
                  calendarStyle: CalendarStyle(
                    outsideDaysVisible: false,
                    todayDecoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle:
                        TextStyle(color: theme.colorScheme.primary),
                    selectedDecoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  onDaySelected: (selected, focused) {
                    setState(() {
                      _selectedDay = DateHelpers.dateOnly(selected);
                      _focusedDay = focused;
                    });
                  },
                  onPageChanged: (focused) => _focusedDay = focused,
                  calendarBuilders: CalendarBuilders<AttendanceEntry>(
                    markerBuilder: (context, day, _) {
                      final entry = entryOn(day);
                      if (entry == null) return null;
                      return Positioned(
                        bottom: 4,
                        child: StatusDot(status: statusFor(entry), size: 6),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _DayDetail(
                day: _selectedDay,
                entry: selectedEntry,
                onEdit: () => showAddEditEntrySheet(
                  context,
                  initialDate: _selectedDay,
                ),
              ),
              const SizedBox(height: 16),
              _Legend(),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayDetail extends ConsumerWidget {
  const _DayDetail({
    required this.day,
    required this.entry,
    required this.onEdit,
  });

  final DateTime day;
  final AttendanceEntry? entry;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);

    final status = entry == null
        ? LateStatus.noEntry
        : LateStatus.fromLateMinutes(
            entry!.lateMinutes,
            gracePeriodMinutes: settings.gracePeriodMinutes,
            veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
          );

    return AppCard(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateHelpers.dayFull(day),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              StatusBadge(status: status, compact: true),
            ],
          ),
          const Divider(height: 24),
          if (entry == null)
            Row(
              children: [
                Icon(Icons.add_circle_outline_rounded,
                    color: theme.colorScheme.primary, size: 18),
                const SizedBox(width: 8),
                Text(
                  'No entry — tap to add one',
                  style: TextStyle(color: theme.colorScheme.primary),
                ),
              ],
            )
          else ...[
            _DetailRow(
              label: 'Arrival time',
              value: TimeUtils.formatTime(
                entry!.arrivalTime,
                use24Hour: settings.use24HourFormat,
              ),
            ),
            _DetailRow(
              label: 'Shift start',
              value: TimeUtils.formatMinutesAsTime(
                entry!.shiftStartMinutes,
                use24Hour: settings.use24HourFormat,
              ),
            ),
            _DetailRow(
              label: 'Late duration',
              value: TimeUtils.formatDuration(entry!.lateMinutes),
              valueColor: status.color,
            ),
            if (entry!.note != null && entry!.note!.isNotEmpty)
              _DetailRow(label: 'Note', value: entry!.note!),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final s in [
            LateStatus.onTime,
            LateStatus.slightlyLate,
            LateStatus.veryLate,
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusDot(status: s),
                const SizedBox(width: 6),
                Text(s.label, style: theme.textTheme.bodySmall),
              ],
            ),
        ],
      ),
    );
  }
}
