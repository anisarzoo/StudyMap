import 'dart:async';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/services/notification_service.dart';
import 'features/auth/services/auth_service.dart';
import 'features/settings/providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FlutterError.onError = (details) {
      try {
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      } catch (_) {
        FlutterError.presentError(details);
      }
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      try {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      } catch (_) {}
      return true;
    };
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
    };
  }

  final sharedPreferences = await SharedPreferences.getInstance();

  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint('Notification service initialization failed: $e');
  }

  // Sign in anonymously without blocking runApp; attach error handler so failures never escape.
  try {
    FirebaseAuth? auth;
    try {
      auth = FirebaseAuth.instance;
    } catch (_) {}
    if (auth != null) {
      final authService = AuthService(auth, GoogleSignIn());
      unawaited(
        authService.signInAnonymouslyIfNeeded().catchError((Object e) {
          debugPrint('Background anonymous sign-in failed: $e');
        }),
      );
    }
  } catch (e) {
    debugPrint('Auth initialization failed: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const StudyMapApp(),
    ),
  );
}
