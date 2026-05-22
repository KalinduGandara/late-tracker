import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/late_status.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../entry/add_edit_entry_sheet.dart';

/// Screen 1 — at-a-glance status for today and the current month.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final today = ref.watch(todayEntryProvider);
    final summary = ref.watch(currentMonthSummaryProvider);
    final theme = Theme.of(context);

    final todayStatus = today == null
        ? LateStatus.noEntry
        : LateStatus.fromLateMinutes(
            today.lateMinutes,
            gracePeriodMinutes: settings.gracePeriodMinutes,
            veryLateThresholdMinutes: settings.veryLateThresholdMinutes,
          );

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(DateFormat('EEEE, d MMMM').format(DateTime.now())),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          sliver: SliverList.list(
            children: [
              _TodayCard(status: todayStatus),
              const SizedBox(height: 20),
              const SectionHeader(
                title: 'This month',
                subtitle: 'Your late attendance so far',
              ),
              // Two rows of cards. Using Rows (instead of a fixed-aspect-ratio
              // GridView) lets each card size to its content, so it never
              // overflows on narrow screens or with larger system font scales.
              // The cards are structurally identical, so they render at equal
              // height without needing CrossAxisAlignment.stretch (which would
              // fail inside this unbounded-height sliver).
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.timelapse_rounded,
                      label: 'Total late time',
                      value:
                          TimeUtils.formatDuration(summary.totalLateMinutes),
                      accent: AppColors.veryLate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      icon: Icons.event_busy_rounded,
                      label: 'Late days',
                      value: '${summary.lateDays}',
                      accent: AppColors.slightlyLate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.check_circle_rounded,
                      label: 'On-time days',
                      value: '${summary.onTimeDays}',
                      accent: AppColors.onTime,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      icon: Icons.event_available_rounded,
                      label: 'Recorded days',
                      value: '${summary.recordedDays}',
                      accent: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _MonthlyTargetCard(),
            ],
          ),
        ),
      ],
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _TodayCard extends ConsumerWidget {
  const _TodayCard({required this.status});

  final LateStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final today = ref.watch(todayEntryProvider);

    return AppCard(
      onTap: () => showAddEditEntrySheet(context),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: status.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(status.icon, color: status.color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's arrival",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      today == null
                          ? 'Not recorded yet'
                          : TimeUtils.formatTime(
                              today.arrivalTime,
                              use24Hour: settings.use24HourFormat,
                            ),
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 16),
          if (today != null && today.lateMinutes > 0)
            Text(
              '${TimeUtils.formatDuration(today.lateMinutes)} late · '
              'shift starts ${TimeUtils.formatMinutesAsTime(settings.shiftStartMinutes, use24Hour: settings.use24HourFormat)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else if (today != null)
            Text(
              'Nicely done — you were on time today.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onTime,
                fontWeight: FontWeight.w500,
              ),
            )
          else
            Row(
              children: [
                Icon(Icons.touch_app_rounded,
                    size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Tap to mark your arrival time',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MonthlyTargetCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summary = ref.watch(currentMonthSummaryProvider);
    final progress = summary.targetProgress.clamp(0.0, 1.0);
    final over = summary.isOverTarget;
    final color = over
        ? AppColors.veryLate
        : progress > 0.75
            ? AppColors.slightlyLate
            : AppColors.onTime;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monthly late budget',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                '${TimeUtils.formatDuration(summary.totalLateMinutes)}'
                ' / ${TimeUtils.formatDuration(summary.monthlyTargetLateMinutes)}',
                style: theme.textTheme.bodySmall?.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor:
                    theme.colorScheme.surfaceContainerHighest,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            over
                ? 'You are over the monthly target.'
                : 'You are within your monthly target.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
