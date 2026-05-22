import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/time_utils.dart';
import '../../providers/statistics_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/month_selector.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_card.dart';

/// Screen 4 — charts and trends for the selected month plus a 6-month view.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(monthlySummaryProvider);
    final byWeekday = ref.watch(lateByWeekdayProvider);
    final dailyTrend = ref.watch(dailyLateTrendProvider);
    final sixMonth = ref.watch(sixMonthTrendProvider);

    return CustomScrollView(
      slivers: [
        const SliverAppBar(pinned: true, title: Text('Statistics')),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          sliver: SliverList.list(
            children: [
              const MonthSelector(),
              const SizedBox(height: 16),
              if (summary.recordedDays == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: EmptyState(
                    icon: Icons.insights_rounded,
                    title: 'No data yet',
                    message:
                        'Record some arrivals to see your monthly trends.',
                  ),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        icon: Icons.timelapse_rounded,
                        label: 'Total late hours',
                        value: TimeUtils.formatDuration(
                            summary.totalLateMinutes),
                        accent: AppColors.veryLate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        icon: Icons.trending_up_rounded,
                        label: 'Avg late / day',
                        value: TimeUtils.formatDuration(
                            summary.averageLateMinutes.round()),
                        accent: AppColors.slightlyLate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionHeader(
                  title: 'Daily late trend',
                  subtitle: 'Late minutes per recorded day',
                ),
                AppCard(
                  child: SizedBox(
                    height: 200,
                    child: _DailyTrendChart(points: dailyTrend),
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(
                  title: 'Most late weekdays',
                  subtitle: 'Average late minutes by day of week',
                ),
                AppCard(
                  child: SizedBox(
                    height: 200,
                    child: _WeekdayChart(values: byWeekday),
                  ),
                ),
                const SizedBox(height: 20),
                _StatusBreakdown(),
              ],
              const SizedBox(height: 20),
              const SectionHeader(
                title: 'Last 6 months',
                subtitle: 'Total late time per month',
              ),
              AppCard(
                child: SizedBox(
                  height: 200,
                  child: _SixMonthChart(points: sixMonth),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyTrendChart extends StatelessWidget {
  const _DailyTrendChart({required this.points});

  final List<DailyLatePoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.isEmpty) {
      return const Center(child: Text('No entries'));
    }

    final maxY = points
        .map((p) => p.lateMinutes)
        .fold<int>(0, (a, b) => a > b ? a : b)
        .toDouble();

    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 10 : maxY * 1.2,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}',
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval:
                  (points.length / 6).ceilToDouble().clamp(1, 31).toDouble(),
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                return Text('${points[idx].day}',
                    style: theme.textTheme.labelSmall);
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: points[i].lateMinutes.toDouble(),
                  width: 10,
                  color: points[i].lateMinutes == 0
                      ? AppColors.onTime
                      : theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WeekdayChart extends StatelessWidget {
  const _WeekdayChart({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxY = values.fold<double>(0, (a, b) => a > b ? a : b);
    final worstIdx = maxY == 0 ? -1 : values.indexOf(maxY);

    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 10 : maxY * 1.25,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (v, _) =>
                  Text('${v.toInt()}', style: theme.textTheme.labelSmall),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) => Text(
                DateHelpers.weekdayShortName(v.toInt() + 1),
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < 7; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  width: 16,
                  color: i == worstIdx
                      ? AppColors.veryLate
                      : theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SixMonthChart extends StatelessWidget {
  const _SixMonthChart({required this.points});

  final List<MonthlyTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxY = points
        .map((p) => p.lateMinutes)
        .fold<int>(0, (a, b) => a > b ? a : b)
        .toDouble();

    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 60 : maxY * 1.2,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (v, _) => Text(
                '${(v / 60).toStringAsFixed(0)}h',
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _monthAbbr(points[idx].month),
                  style: theme.textTheme.labelSmall,
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: points[i].lateMinutes.toDouble(),
                  width: 18,
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _monthAbbr(DateTime d) =>
      ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
        'Nov', 'Dec'][d.month - 1];
}

class _StatusBreakdown extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(monthlySummaryProvider);
    final total = summary.recordedDays;
    if (total == 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    Widget bar(String label, int count, Color color) {
      final fraction = count / total;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: theme.textTheme.bodySmall),
                Text('$count days',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: color)),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                color: color,
                backgroundColor:
                    theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Status breakdown',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          bar('On time', summary.onTimeDays, AppColors.onTime),
          bar('Slightly late', summary.slightlyLateDays,
              AppColors.slightlyLate),
          bar('Very late', summary.veryLateDays, AppColors.veryLate),
        ],
      ),
    );
  }
}
