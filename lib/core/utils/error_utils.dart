import 'package:flutter/foundation.dart';

/// Maps internal exceptions to safe, user-facing messages and logs details.
String userFriendlyError(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  debugPrint('StudyMap error: $error');
  final message = error.toString();
  if (message.contains('UNIQUE constraint') || message.contains('already exists')) {
    return 'This item already exists.';
  }
  if (message.contains('network') ||
      message.contains('SocketException') ||
      message.contains('unavailable')) {
    return 'Network error. Please check your connection and try again.';
  }
  if (message.contains('permission') || message.contains('denied')) {
    return 'Permission denied. Please check app permissions in settings.';
  }
  if (message.contains('not found on device')) {
    return 'The attached file could not be found on this device.';
  }
  return fallback;
}

