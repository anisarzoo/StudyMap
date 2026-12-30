import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/enums/study_activity_type.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../subjects/providers/subject_provider.dart';
import '../providers/analytics_providers.dart';
import '../providers/analytics_state.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _touchedPieIndex = -1;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analyticsProvider);
    final selectedTab = ref.watch(selectedAnalyticsTabProvider);
    final subjectsAsync = ref.watch(allSubjectsIncludingArchivedProvider);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Analytics',
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 24),
        ),
      ),
      body: subjectsAsync.when(
        data: (subjects) {
          if (state.isLoading && state.dailySummaries.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabs(context, selectedTab),
                const SizedBox(height: 24),
                _buildStudyTimeSection(context, state, selectedTab),
                const SizedBox(height: 32),
                _buildConsistencyHeatmap(context, state),
                const SizedBox(height: 32),
                _buildTimeBySubject(context, state, subjects),
                const SizedBox(height: 32),
                _buildTimeByActivity(context, state),
                const SizedBox(height: 32),
                _buildTimeOfDaySection(context, state),
                const SizedBox(height: 32),
                _buildTopTopics(context, state),
                const SizedBox(height: 48),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Could not load analytics. Please try again.'),
        ),
      ),
    );
  }

  Widget _buildTabs(BuildContext context, String selectedTab) {
    const tabs = ['7 Days', '30 Days', '90 Days', 'All Time'];
    final colorScheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: tabs.map((tab) {
          final isSelected = tab == selectedTab;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() => _touchedPieIndex = -1);
                ref.read(selectedAnalyticsTabProvider.notifier).state = tab;
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tab,
                  style: TextStyle(
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStudyTimeSection(
    BuildContext context,
    AnalyticsState state,
    String selectedTab,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final showDelta = selectedTab != 'All Time' &&
        (state.previousPeriodSeconds > 0 || state.totalTimeSeconds > 0);

    Widget? deltaBadge;
    if (showDelta) {
      if (state.previousPeriodSeconds == 0) {
        deltaBadge = _buildDeltaPill(
          label: 'New activity',
          color: AppColors.success,
          icon: Icons.trending_up_rounded,
        );
      } else {
        final diff = state.totalTimeSeconds - state.previousPeriodSeconds;
        final pct = ((diff / state.previousPeriodSeconds) * 100).round();
        final isUp = pct > 0;
        final isFlat = pct == 0;
        deltaBadge = _buildDeltaPill(
          label: isFlat ? 'Same as prev' : '${isUp ? '+' : ''}$pct% vs prev',
          color: isFlat
              ? colorScheme.onSurfaceVariant
              : (isUp ? AppColors.success : AppColors.error),
          icon: isFlat
              ? Icons.trending_flat_rounded
              : (isUp
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded),
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Study Time',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            '$selectedTab Total',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                formatStudyDuration(state.totalTimeSeconds),
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              ?deltaBadge,
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 190,
            child: _buildLineChart(
              context,
              state.dailySummaries,
              selectedTab,
              state.windowDays,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatMetric(
                context,
                'Daily Average',
                formatStudyDuration(state.averageDaySeconds),
              ),
              _buildStatMetric(
                context,
                'Longest Day',
                formatStudyDuration(state.longestDaySeconds),
              ),
              _buildStatMetric(context, 'Sessions', '${state.totalSessions}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeltaPill({
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatMetric(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildLineChart(
    BuildContext context,
    List<DailyStudySummary> summaries,
    String selectedTab,
    int windowDays,
  ) {
    int days;
    if (selectedTab == '30 Days') {
      days = 30;
    } else if (selectedTab == '90 Days') {
      days = 90;
    } else if (selectedTab == 'All Time') {
      days = windowDays < 7 ? 7 : windowDays;
    } else {
      days = 7;
    }

    final startOfToday = startOfLocalDay(DateTime.now());
    final byDay = <DateTime, int>{
      for (final s in summaries) startOfLocalDay(s.date): s.totalStudySeconds,
    };

    final spots = <FlSpot>[];
    double maxY = 0;

    for (int i = 0; i < days; i++) {
      final date = addCalendarDays(startOfToday, i - (days - 1));
      final hours = (byDay[date] ?? 0) / 3600.0;
      if (hours > maxY) maxY = hours;
      spots.add(FlSpot(i.toDouble(), hours));
    }

    final chartMaxY = maxY <= 0 ? 1.0 : (maxY * 1.2);
    final hInterval = chartMaxY / 3;
    final labelColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final gridColor = Theme.of(context).dividerColor.withValues(alpha: 0.25);

    return LineChart(
      LineChartData(
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) =>
                Theme.of(context).colorScheme.inverseSurface,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.round();
                final date = addCalendarDays(startOfToday, idx - (days - 1));
                final secs = (spot.y * 3600).round();
                return LineTooltipItem(
                  '${DateFormat('MMM d').format(date)}\n${formatStudyDuration(secs)}',
                  TextStyle(
                    color: Theme.of(context).colorScheme.onInverseSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: hInterval,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: gridColor, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (days / 4).clamp(1, days).toDouble(),
              getTitlesWidget: (value, meta) {
                final idx = value.round();
                if (idx < 0 || idx >= days) return const SizedBox();
                final date = addCalendarDays(startOfToday, idx - (days - 1));
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('MMM d').format(date),
                    style: TextStyle(color: labelColor, fontSize: 10),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: hInterval,
              reservedSize: 36,
              getTitlesWidget: (value, meta) {
                if (value <= 0.01) return const SizedBox();
                final label = value >= 1
                    ? '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}h'
                    : '${(value * 60).round()}m';
                return Text(
                  label,
                  style: TextStyle(color: labelColor, fontSize: 10),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (days - 1).toDouble(),
        minY: 0,
        maxY: chartMaxY,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: days <= 30),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.3),
                  AppColors.primary.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsistencyHeatmap(BuildContext context, AnalyticsState state) {
    final colorScheme = Theme.of(context).colorScheme;
    final today = startOfLocalDay(DateTime.now());
    final maxSec = state.heatmapCounts.values.fold<int>(
      0,
      (best, v) => v > best ? v : best,
    );

    Color cellColor(int seconds) {
      if (seconds <= 0) {
        return colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);
      }
      final ratio = maxSec > 0 ? seconds / maxSec : 0.0;
      if (ratio < 0.25) return AppColors.primary.withValues(alpha: 0.28);
      if (ratio < 0.5) return AppColors.primary.withValues(alpha: 0.52);
      if (ratio < 0.75) return AppColors.primary.withValues(alpha: 0.76);
      return AppColors.primary;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '12-Week Consistency',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Less',
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  for (final alpha in [0.0, 0.28, 0.52, 0.76, 1.0])
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: alpha == 0.0
                            ? colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.55)
                            : AppColors.primary.withValues(alpha: alpha),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(
                    'More',
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(12, (weekIdx) {
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Column(
                    children: List.generate(7, (dayIdx) {
                      final offset = (11 - weekIdx) * 7 + (6 - dayIdx);
                      final date = addCalendarDays(today, -offset);
                      final seconds = state.heatmapCounts[date] ?? 0;
                      return Tooltip(
                        message:
                            '${DateFormat('MMM d').format(date)}: ${formatStudyDuration(seconds)}',
                        child: Container(
                          width: 18,
                          height: 18,
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: cellColor(seconds),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBySubject(
    BuildContext context,
    AnalyticsState state,
    List<Subject> subjects,
  ) {
    final totalFromSessions =
        state.timeBySubjectId.values.fold<int>(0, (a, b) => a + b);

    if (totalFromSessions <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Time by Subject',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'No subject data for this period.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final subjectMap = {for (final s in subjects) s.id: s};
    final entries = state.timeBySubjectId.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final sections = <PieChartSectionData>[];
    final legendItems = <Widget>[];

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isTouched = i == _touchedPieIndex;
      final subject = subjectMap[entry.key];
      final color = subject?.displayColor ??
          AppColors.subjectColors[i % AppColors.subjectColors.length];
      final name = subject == null
          ? 'Deleted Subject'
          : (subject.isArchived ? '${subject.name} (Archived)' : subject.name);
      final percentage = (entry.value / totalFromSessions) * 100;

      sections.add(
        PieChartSectionData(
          color: color,
          value: percentage,
          title: isTouched ? '${percentage.toStringAsFixed(0)}%' : '',
          titleStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          radius: isTouched ? 28 : 20,
        ),
      );
      legendItems.add(
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() {
            _touchedPieIndex = _touchedPieIndex == i ? -1 : i;
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
            child: _buildSubjectLegend(
              context,
              color,
              name,
              '${percentage.toStringAsFixed(1)}%',
              isSelected: isTouched,
            ),
          ),
        ),
      );
      legendItems.add(const SizedBox(height: 6));
    }

    final selectedEntry =
        (_touchedPieIndex >= 0 && _touchedPieIndex < entries.length)
            ? entries[_touchedPieIndex]
            : null;
    final centerPrimary = selectedEntry != null
        ? formatStudyDuration(selectedEntry.value)
        : formatStudyDuration(totalFromSessions);
    final centerSecondary = selectedEntry != null
        ? (subjectMap[selectedEntry.key]?.name ?? 'Subject')
        : 'Total';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Time by Subject',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              SizedBox(
                height: 136,
                width: 136,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (!event.isInterestedForInteractions ||
                                response == null ||
                                response.touchedSection == null) {
                              return;
                            }
                            final idx =
                                response.touchedSection!.touchedSectionIndex;
                            setState(() {
                              _touchedPieIndex =
                                  (idx < 0 || idx == _touchedPieIndex)
                                      ? -1
                                      : idx;
                            });
                          },
                        ),
                        sectionsSpace: 2,
                        centerSpaceRadius: 42,
                        sections: sections,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            centerPrimary,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            centerSecondary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: legendItems,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectLegend(
    BuildContext context,
    Color color,
    String name,
    String percentage, {
    bool isSelected = false,
  }) {
    return Row(
      children: [
        Container(
          width: isSelected ? 10 : 8,
          height: isSelected ? 10 : 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          percentage,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildTimeByActivity(BuildContext context, AnalyticsState state) {
    final total = state.timeByActivity.values.fold<int>(0, (a, b) => a + b);
    final colorScheme = Theme.of(context).colorScheme;
    if (total <= 0) return const SizedBox.shrink();

    final entries = state.timeByActivity.entries
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Time by Activity',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...entries.map((entry) {
            final fraction = entry.value / total;
            final color = _activityColor(entry.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key.displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        formatStudyDuration(entry.value),
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 8,
                      backgroundColor: color.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTimeOfDaySection(BuildContext context, AnalyticsState state) {
    final total = state.timeByTimeOfDay.values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    const buckets = [
      ('Morning', '5 AM – 12 PM', AppColors.warning),
      ('Afternoon', '12 PM – 5 PM', AppColors.primary),
      ('Evening', '5 PM – 9 PM', AppColors.info),
      ('Night', '9 PM – 5 AM', Colors.indigo),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Productive Time of Day',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...buckets.map((bucket) {
            final (name, range, color) = bucket;
            final seconds = state.timeByTimeOfDay[name] ?? 0;
            final fraction = seconds / total;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$name ($range)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        formatStudyDuration(seconds),
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 8,
                      backgroundColor: color.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTopTopics(BuildContext context, AnalyticsState state) {
    final total = state.timeByTopicId.values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return const SizedBox.shrink();

    final topEntries = (state.timeByTopicId.entries
            .where((e) => e.value > 0)
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(5)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Topics',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...topEntries.map((entry) {
            final topic =
                ref.watch(topicFutureProvider(entry.key)).valueOrNull;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      topic?.name ?? 'Topic',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatStudyDuration(entry.value),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Color _activityColor(StudyActivityType type) {
    switch (type) {
      case StudyActivityType.reading:
        return AppColors.info;
      case StudyActivityType.writing:
        return Colors.purple.shade400;
      case StudyActivityType.problemSolving:
        return AppColors.warning;
      case StudyActivityType.flashcards:
        return AppColors.success;
      case StudyActivityType.revision:
        return AppColors.primary;
      case StudyActivityType.other:
        return Colors.blueGrey;
    }
  }
}
