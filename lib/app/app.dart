import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/backup_service.dart';
import '../core/services/notification_service.dart';
import '../features/reviews/providers/notification_controller.dart';
import '../features/settings/providers/settings_provider.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class StudyMapApp extends ConsumerStatefulWidget {
  const StudyMapApp({super.key});

  @override
  ConsumerState<StudyMapApp> createState() => _StudyMapAppState();
}

class _StudyMapAppState extends ConsumerState<StudyMapApp> {
  @override
  void initState() {
    super.initState();
    NotificationService().pendingRoute.addListener(_onNotificationRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onNotificationRoute();
      if (ref.read(settingsProvider).autoBackupEnabled) {
        ref.read(backupServiceProvider).runAutoBackupIfDue();
      }
    });
  }

  @override
  void dispose() {
    NotificationService().pendingRoute.removeListener(_onNotificationRoute);
    super.dispose();
  }

  void _onNotificationRoute() {
    final notifier = NotificationService().pendingRoute;
    final route = notifier.value;
    if (route == null || route.isEmpty) return;
    notifier.value = null;

    final router = ref.read(goRouterProvider);
    if (route == '/focus') {
      router.push('/focus');
    } else {
      router.go(route);
    }
  }

  @override
  Widget build(BuildContext context) {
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
