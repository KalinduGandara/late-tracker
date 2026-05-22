import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_helpers.dart';
import '../providers/attendance_provider.dart';

/// A prev / label / next control bound to [selectedMonthProvider]. Shared by
/// the calendar, list and statistics screens. Cannot navigate into the future.
class MonthSelector extends ConsumerWidget {
  const MonthSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final theme = Theme.of(context);
    final now = DateHelpers.monthStart(DateTime.now());
    final atCurrentMonth = !month.isBefore(now);

    void shift(int delta) {
      ref.read(selectedMonthProvider.notifier).state =
          DateTime(month.year, month.month + delta);
    }

    return Container(
      decoration: BoxDecoration(
        color:
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => shift(-1),
            icon: const Icon(Icons.chevron_left_rounded),
            tooltip: 'Previous month',
          ),
          Expanded(
            child: Center(
              child: Text(
                DateHelpers.monthLabel(month),
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          IconButton(
            onPressed: atCurrentMonth ? null : () => shift(1),
            icon: const Icon(Icons.chevron_right_rounded),
            tooltip: 'Next month',
          ),
        ],
      ),
    );
  }
}
