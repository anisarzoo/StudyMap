import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../app/theme/app_colors.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _selectedTab = '30 Days';

  @override
  Widget build(BuildContext context) {
    final weeklyAsync = ref.watch(weeklySummariesProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Analytics',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: weeklyAsync.when(
        data: (summaries) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabs(),
                const SizedBox(height: 24),
                _buildStudyTimeSection(summaries),
                const SizedBox(height: 32),
                _buildTimeBySubject(),
                const SizedBox(height: 48),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, stack) => const Center(child: Text('Error loading analytics')),
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = ['7 Days', '30 Days', '90 Days', 'All Time'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: tabs.map((tab) {
          final isActive = _selectedTab == tab;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = tab),
            child: Column(
              children: [
                Text(
                  tab,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive ? AppColors.primary : Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 8),
                if (isActive)
                  Container(
                    height: 2,
                    width: 40,
                    color: AppColors.primary,
                  )
                else
                  const SizedBox(height: 2),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStudyTimeSection(List<DailyStudySummary> summaries) {
    int totalSeconds = 0;
    int totalSessions = 0;
    for (var s in summaries) {
      totalSeconds += s.totalStudySeconds;
      totalSessions += s.sessionsCompleted;
    }
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final avgSeconds = summaries.isNotEmpty ? totalSeconds ~/ summaries.length : 0;
    final avgH = avgSeconds ~/ 3600;
    final avgM = (avgSeconds % 3600) ~/ 60;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Study Time', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('$_selectedTab Total', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
          const SizedBox(height: 8),
          Text(
            '${h}h ${m}m',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 180,
            child: _buildLineChart(summaries),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatMetric('Daily Average', '${avgH}h ${avgM}m'),
              _buildStatMetric('Longest Day', '3h 45m'), // mock
              _buildStatMetric('Sessions', '$totalSessions'),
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

  Widget _buildLineChart(List<DailyStudySummary> summaries) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final List<FlSpot> spots = [];
    double maxY = 0;

    for (int i = 0; i < 7; i++) {
      final date = startOfToday.subtract(Duration(days: 6 - i));
      final summary = summaries.cast<DailyStudySummary?>().firstWhere(
            (s) => s?.date.year == date.year && s?.date.month == date.month && s?.date.day == date.day,
            orElse: () => null,
          );
      final hours = (summary?.totalStudySeconds ?? 0) / 3600.0;
      if (hours > maxY) maxY = hours;
      spots.add(FlSpot(i.toDouble(), hours));
    }
    maxY = maxY < 1 ? 1 : maxY * 1.2;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 3 > 0 ? maxY / 3 : 1,
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final date = startOfToday.subtract(Duration(days: 6 - value.toInt()));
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
        maxX: 6,
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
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

  Widget _buildTimeBySubject() {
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
                        sections: [
                          PieChartSectionData(color: Colors.indigo.shade400, value: 45, title: '', radius: 20),
                          PieChartSectionData(color: Colors.teal.shade400, value: 25, title: '', radius: 20),
                          PieChartSectionData(color: Colors.green.shade400, value: 20, title: '', radius: 20),
                          PieChartSectionData(color: Colors.orange.shade400, value: 10, title: '', radius: 20),
                        ],
                      ),
                    ),
                    const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('42h', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        Text('Total', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                child: Column(
                  children: [
                    _buildSubjectLegend(Colors.indigo.shade400, 'Physics', '45%'),
                    const SizedBox(height: 12),
                    _buildSubjectLegend(Colors.teal.shade400, 'Chemistry', '25%'),
                    const SizedBox(height: 12),
                    _buildSubjectLegend(Colors.green.shade400, 'Biology', '20%'),
                    const SizedBox(height: 12),
                    _buildSubjectLegend(Colors.orange.shade400, 'Math', '10%'),
                  ],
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
