import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';
import '../features/settings/providers/settings_provider.dart';
import '../features/reviews/providers/notification_controller.dart';

class StudyMapApp extends ConsumerWidget {
  const StudyMapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Initialize notification controller to listen for background state
    // Wrapped in try-catch so a failure here doesn't block the entire app
    try {
      ref.watch(notificationControllerProvider);
    } catch (e) {
      debugPrint('Notification controller failed to initialize: $e');
    }

    final goRouter = ref.watch(goRouterProvider);
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: 'StudyMap',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      routerConfig: goRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
