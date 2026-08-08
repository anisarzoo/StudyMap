import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../data/models/daily_study_summary.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeklyAsync = ref.watch(weeklySummariesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: weeklyAsync.when(
        data: (summaries) {
          if (summaries.isEmpty) {
            return const Center(child: Text('No study data yet.'));
          }
          return _buildDashboard(context, summaries);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, stack) => const Center(child: Text('Error loading analytics')),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, List<DailyStudySummary> summaries) {
    int totalSeconds = 0;
    int totalSessions = 0;
    int totalFlashcards = 0;

    for (var s in summaries) {
      totalSeconds += s.totalStudySeconds;
      totalSessions += s.sessionsCompleted;
      totalFlashcards += s.flashcardsReviewed;
    }

    final averageSessionLength = totalSessions > 0 ? (totalSeconds / totalSessions).round() : 0;

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildSummaryCards(context, totalSeconds, totalSessions, totalFlashcards),
        const SizedBox(height: 32),
        Text('Study Time (Last 7 Days)', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 24),
        SizedBox(
          height: 300,
          child: _buildBarChart(context, summaries),
        ),
        const SizedBox(height: 32),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.timer),
          title: const Text('Average Session Length'),
          trailing: Text('${averageSessionLength ~/ 60}m ${averageSessionLength % 60}s'),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.flash_on),
          title: const Text('Avg. Flashcards per day'),
          trailing: Text((totalFlashcards / 7).toStringAsFixed(1)),
        ),
      ],
    );
  }

  Widget _buildSummaryCards(BuildContext context, int totalSeconds, int totalSessions, int totalFlashcards) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'Time',
            value: '${h}h ${m}m',
            icon: Icons.access_time,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            title: 'Sessions',
            value: '$totalSessions',
            icon: Icons.check_circle_outline,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            title: 'Cards',
            value: '$totalFlashcards',
            icon: Icons.style,
          ),
        ),
      ],
    );
  }

  Widget _buildBarChart(BuildContext context, List<DailyStudySummary> summaries) {
    // Generate the last 7 days including today
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    
    final List<BarChartGroupData> barGroups = [];
    final Map<int, String> bottomTitles = {};
    
    double maxY = 0;

    for (int i = 0; i < 7; i++) {
      final date = startOfToday.subtract(Duration(days: 6 - i));
      final summary = summaries.cast<DailyStudySummary?>().firstWhere(
            (s) => s?.date.year == date.year && s?.date.month == date.month && s?.date.day == date.day,
            orElse: () => null,
          );

      final hours = (summary?.totalStudySeconds ?? 0) / 3600.0;
      if (hours > maxY) maxY = hours;

      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: hours,
              color: Theme.of(context).colorScheme.primary,
              width: 20,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );

      bottomTitles[i] = DateFormat('E').format(date); // Mon, Tue, etc.
    }

    // Add some padding to maxY
    maxY = maxY < 1 ? 1 : maxY * 1.2;

    return BarChart(
      BarChartData(
        maxY: maxY,
        barGroups: barGroups,
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    bottomTitles[value.toInt()] ?? '',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value == maxY) return const SizedBox();
                return Text('${value.toStringAsFixed(1)}h', style: const TextStyle(fontSize: 12));
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
