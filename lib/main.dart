import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'app/app.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/auth/services/auth_service.dart';

import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase — wrapped in try-catch so the app always starts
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
    // Still set a global error handler even without Crashlytics
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
    };
  }

  final sharedPreferences = await SharedPreferences.getInstance();

  // Initialize notifications — must not block app startup
  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint('Notification service initialization failed: $e');
  }

  // Sign in anonymously if no user is signed in (don't await so we don't block runApp)
  try {
    FirebaseAuth? auth;
    try {
      auth = FirebaseAuth.instance;
    } catch (_) {}
    if (auth != null) {
      final authService = AuthService(auth, GoogleSignIn());
      authService.signInAnonymouslyIfNeeded();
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
