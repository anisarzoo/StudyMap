import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/date_utils.dart';

/// Emits the current local calendar date (midnight) and updates automatically
/// right after each midnight rollover.
final currentLocalDateProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  Timer? timer;

  void scheduleNext() {
    final now = DateTime.now();
    final tomorrow = addCalendarDays(startOfLocalDay(now), 1);
    final delay = tomorrow.difference(now) + const Duration(seconds: 1);
    timer = Timer(delay, () {
      if (!controller.isClosed) {
        controller.add(startOfLocalDay(DateTime.now()));
        scheduleNext();
      }
    });
  }

  controller.add(startOfLocalDay(DateTime.now()));
  scheduleNext();

  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Emits `DateTime.now()` every minute so due reviews/flashcards stay fresh
/// while the app remains open.
final currentMinuteTickProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  controller.add(DateTime.now());
  final timer = Timer.periodic(const Duration(minutes: 1), (_) {
    if (!controller.isClosed) {
      controller.add(DateTime.now());
    }
  });

  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });

  return controller.stream;
});

