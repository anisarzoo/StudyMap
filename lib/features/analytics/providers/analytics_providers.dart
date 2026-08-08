import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/daily_study_summary.dart';
import '../../../data/repositories/daily_summary_repository.dart';

final weeklySummariesProvider = StreamProvider<List<DailyStudySummary>>((ref) {
  final repo = ref.watch(dailySummaryRepositoryProvider);
  return repo.watchWeeklySummaries();
});
