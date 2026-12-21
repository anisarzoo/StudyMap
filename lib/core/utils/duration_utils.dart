String formatStudyDuration(int seconds, {bool showZeroMinutes = true}) {
  final safe = seconds < 0 ? 0 : seconds;
  if (safe == 0) return showZeroMinutes ? '0m' : '0s';
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  if (hours > 0) {
    return '${hours}h ${minutes}m';
  }
  if (minutes > 0) {
    return '${minutes}m';
  }
  return showZeroMinutes ? '<1m' : '${safe}s';
}

String formatTimerClock(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final secs = safe % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = secs.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$mm:$ss';
  }
  return '$mm:$ss';
}

String formatFileSizeBytes(int? bytes) {
  if (bytes == null || bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String pluralize(int count, String singular, [String? plural]) {
  return '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';
}

