import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../data/models/subject.dart';
import '../../../app/theme/app_colors.dart';
import '../../subjects/providers/subject_provider.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analyticsProvider);
    final selectedTab = ref.watch(selectedAnalyticsTabProvider);
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Analytics',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w500, fontSize: 24),
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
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
                _buildTabs(selectedTab),
                const SizedBox(height: 24),
                _buildStudyTimeSection(state, selectedTab),
                const SizedBox(height: 32),
                _buildTimeBySubject(state, subjects),
                const SizedBox(height: 48),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => const Center(child: Text('Error loading analytics')),
      ),
    );
  }

  Widget _buildTabs(String selectedTab) {
    final tabs = ['7 Days', '30 Days', '90 Days', 'All Time'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: tabs.map((tab) {
          final isSelected = tab == selectedTab;
          return GestureDetector(
            onTap: () {
              ref.read(selectedAnalyticsTabProvider.notifier).state = tab;
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black87 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tab,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStudyTimeSection(dynamic state, String selectedTab) {
    final h = state.totalTimeSeconds ~/ 3600;
    final m = (state.totalTimeSeconds % 3600) ~/ 60;
    
    final avgH = state.averageDaySeconds ~/ 3600;
    final avgM = (state.averageDaySeconds % 3600) ~/ 60;
    
    final longH = state.longestDaySeconds ~/ 3600;
    final longM = (state.longestDaySeconds % 3600) ~/ 60;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Study Time', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('$selectedTab Total', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
          const SizedBox(height: 8),
          Text(
            '${h}h ${m}m',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 180,
            child: _buildLineChart(state.dailySummaries, selectedTab),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatMetric('Daily Average', '${avgH}h ${avgM}m'),
              _buildStatMetric('Longest Day', '${longH}h ${longM}m'),
              _buildStatMetric('Sessions', '${state.totalSessions}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildLineChart(List<DailyStudySummary> summaries, String selectedTab) {
    int days = 7;
    if (selectedTab == '30 Days') days = 30;
    if (selectedTab == '90 Days') days = 90;
    if (selectedTab == 'All Time') days = 365;

    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final List<FlSpot> spots = [];
    double maxY = 0;

    for (int i = 0; i < days; i++) {
      final date = startOfToday.subtract(Duration(days: (days - 1) - i));
      final summary = summaries.cast<DailyStudySummary?>().firstWhere(
            (s) => s?.date.year == date.year && s?.date.month == date.month && s?.date.day == date.day,
            orElse: () => null,
          );

      final hours = summary != null ? summary.totalStudySeconds / 3600.0 : 0.0;
      if (hours > maxY) maxY = hours;
      spots.add(FlSpot(i.toDouble(), hours));
    }

    if (maxY == 0) maxY = 1;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 3 > 0 ? maxY / 3 : 1,
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: days / 4 > 0 ? days / 4 : 1,
              getTitlesWidget: (value, meta) {
                if (value < 0 || value >= days) return const SizedBox();
                final date = startOfToday.subtract(Duration(days: (days - 1) - value.toInt()));
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('MMM d').format(date),
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: maxY / 3 > 0 ? maxY / 3 : 1,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == maxY) return const SizedBox();
                return Text('${value.toInt()}h', style: TextStyle(color: Colors.grey.shade500, fontSize: 10));
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: days - 1.0,
        minY: 0,
        maxY: maxY * 1.2,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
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

  Widget _buildTimeBySubject(dynamic state, List<Subject> subjects) {
    if (state.timeBySubjectId.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Text('No subject data for this period.'),
      );
    }

    // Prepare pie chart sections
    final sections = <PieChartSectionData>[];
    final legendItems = <Widget>[];

    final colors = [
      Colors.indigo.shade400,
      Colors.teal.shade400,
      Colors.orange.shade400,
      Colors.red.shade400,
      Colors.purple.shade400,
      Colors.blue.shade400,
    ];

    int colorIndex = 0;
    
    // Convert to list to sort by time
    final entries = state.timeBySubjectId.entries.toList();
    entries.sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value)); // descending
      
    final totalSec = state.totalTimeSeconds;
    
    for (final entry in entries) {
      if (entry.value == 0) continue;
      
      final subjectId = entry.key;
      final subject = subjects.firstWhere((s) => s.id == subjectId, orElse: () => Subject(id: '', name: 'Unknown', colorIndex: 0, iconName: '', sortOrder: 0, isArchived: false, createdAt: DateTime.now(), updatedAt: DateTime.now()));
      
      final color = colors[colorIndex % colors.length];
      colorIndex++;
      
      final percentage = (entry.value / totalSec) * 100;
      
      sections.add(
        PieChartSectionData(
          color: color,
          value: percentage,
          title: '',
          radius: 20,
        ),
      );
      
      legendItems.add(_buildSubjectLegend(color, subject.name, '${percentage.toStringAsFixed(1)}%'));
      legendItems.add(const SizedBox(height: 12));
    }

    final h = totalSec ~/ 3600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Time by Subject', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                        Text('${h}h', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const Text('Total', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                child: Column(
                  children: legendItems,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectLegend(Color color, String name, String percentage) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(name, style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
        const Spacer(),
        Text(percentage, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}
