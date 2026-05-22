import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/attendance_entry.dart';
import '../../../data/models/late_status.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/month_selector.dart';
import '../entry/add_edit_entry_sheet.dart';

/// Screen 3 — chronological history with month filtering, text search and
/// swipe-to-edit / swipe-to-delete gestures.
class ListScreen extends ConsumerStatefulWidget {
  const ListScreen({super.key});

  @override
  ConsumerState<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends ConsumerState<ListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final monthEntries = ref.watch(monthlyEntriesProvider);

    // Newest first, optionally filtered by note / weekday search.
    final entries = monthEntries.reversed.where((e) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return (e.note?.toLowerCase().contains(q) ?? false) ||
          DateHelpers.dayCompact(e.date).toLowerCase().contains(q);
    }).toList();

    return CustomScrollView(
      slivers: [
        const SliverAppBar(pinned: true, title: Text('History')),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          sliver: SliverList.list(
            children: [
              const MonthSelector(),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search notes or dates…',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        if (entries.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.event_note_rounded,
              title: 'No entries',
              message: _query.isEmpty
                  ? 'No arrivals recorded for this month yet.'
                  : 'No entries match your search.',
              action: FilledButton.icon(
                onPressed: () => showAddEditEntrySheet(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add arrival'),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList.separated(
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _EntryTile(
                entry: entries[i],
                use24Hour: settings.use24HourFormat,
                status: LateStatus.fromLateMinutes(
                  entries[i].lateMinutes,
                  gracePeriodMinutes: settings.gracePeriodMinutes,
                  veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
                ),
                onEdit: () => showAddEditEntrySheet(
                  context,
                  initialDate: entries[i].date,
                ),
                onDelete: () => _confirmDelete(entries[i]),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(AttendanceEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete entry?'),
        content: Text(
          'The arrival record for ${DateHelpers.dayCompact(entry.date)} '
          'will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(attendanceProvider.notifier).delete(entry.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entry deleted')),
        );
      }
    }
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.status,
    required this.use24Hour,
    required this.onEdit,
    required this.onDelete,
  });

  final AttendanceEntry entry;
  final LateStatus status;
  final bool use24Hour;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Slidable(
      key: ValueKey(entry.id),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.5,
        children: [
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
            icon: Icons.edit_rounded,
            label: 'Edit',
            borderRadius: BorderRadius.circular(16),
          ),
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: status.color,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Delete',
            borderRadius: BorderRadius.circular(16),
          ),
        ],
      ),
      child: AppCard(
        onTap: onEdit,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: status.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${entry.date.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: status.color,
                    ),
                  ),
                  Text(
                    DateHelpers.weekdayShort(entry.date),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: status.color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.login_rounded,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        TimeUtils.formatTime(entry.arrivalTime,
                            use24Hour: use24Hour),
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '· shift '
                        '${TimeUtils.formatMinutesAsTime(entry.shiftStartMinutes, use24Hour: use24Hour)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (entry.note != null && entry.note!.isNotEmpty)
                    Text(
                      entry.note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    Text(
                      status.label,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: status.color),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  entry.lateMinutes > 0
                      ? TimeUtils.formatDuration(entry.lateMinutes)
                      : 'On time',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: status.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.lateMinutes > 0 ? 'late' : '',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
