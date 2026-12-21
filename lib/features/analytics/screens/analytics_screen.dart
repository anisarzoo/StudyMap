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

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                _buildTabs(context, ref, selectedTab),
                const SizedBox(height: 24),
                _buildStudyTimeSection(context, state, selectedTab),
                const SizedBox(height: 32),
                _buildTimeBySubject(context, state, subjects),
                const SizedBox(height: 32),
                _buildTimeByActivity(context, state),
                const SizedBox(height: 32),
                _buildTopTopics(context, ref, state),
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

  Widget _buildTabs(BuildContext context, WidgetRef ref, String selectedTab) {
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
          Text(
            formatStudyDuration(state.totalTimeSeconds),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 180,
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
          title: '',
          radius: 20,
        ),
      );
      legendItems.add(
        _buildSubjectLegend(
          context,
          color,
          name,
          '${percentage.toStringAsFixed(1)}%',
        ),
      );
      legendItems.add(const SizedBox(height: 10));
    }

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
                height: 120,
                width: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: sections,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatStudyDuration(totalFromSessions),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 10,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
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
    String percentage,
  ) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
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

  Widget _buildTopTopics(
    BuildContext context,
    WidgetRef ref,
    AnalyticsState state,
  ) {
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
