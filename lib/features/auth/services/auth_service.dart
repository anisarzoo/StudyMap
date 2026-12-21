import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  FirebaseAuth? auth;
  try {
    auth = FirebaseAuth.instance;
  } catch (e) {
    debugPrint('FirebaseAuth.instance error: $e');
  }
  return AuthService(auth, GoogleSignIn());
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

class AuthService {
  final FirebaseAuth? _auth;
  final GoogleSignIn _googleSignIn;

  AuthService(this._auth, this._googleSignIn);

  Stream<User?> get authStateChanges =>
      _auth?.userChanges() ?? const Stream.empty();

  User? get currentUser => _auth?.currentUser;

  Future<void> signInAnonymouslyIfNeeded() async {
    if (_auth == null) return;
    try {
      if (currentUser == null) {
        await _auth.signInAnonymously();
      }
    } catch (e) {
      debugPrint('signInAnonymously error: $e');
    }
  }

  /// Links Google credentials to the current anonymous user, or signs in
  /// directly if anonymous sign-in is unavailable or the credential is already
  /// linked to another account. Returns `true` if sign-in/link completed.
  Future<bool> linkWithGoogle() async {
    if (_auth == null) {
      throw Exception('Account services are unavailable right now.');
    }

    if (currentUser == null) {
      await signInAnonymouslyIfNeeded();
    }

    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      return false; // User cancelled
    }

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;
    if (googleAuth.idToken == null && googleAuth.accessToken == null) {
      throw Exception('Google sign-in did not return valid credentials.');
    }

    final AuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final activeUser = currentUser;
    if (activeUser == null) {
      await _auth.signInWithCredential(credential);
      return true;
    }

    try {
      final userCredential = await activeUser.linkWithCredential(credential);
      final linkedUser = userCredential.user;
      if (linkedUser != null) {
        if ((linkedUser.displayName == null ||
                linkedUser.displayName!.trim().isEmpty) &&
            googleUser.displayName != null) {
          await linkedUser.updateDisplayName(googleUser.displayName);
        }
        await linkedUser.reload();
      }
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        await _auth.signInWithCredential(credential);
        return true;
      }
      rethrow;
    }
  }

  Future<void> unlinkGoogle() async {
    final user = currentUser;
    if (user == null) return;
    final hasGoogle = user.providerData
        .any((info) => info.providerId == 'google.com');
    if (hasGoogle) {
      await user.unlink('google.com');
      try {
        await _googleSignIn.signOut();
      } catch (e) {
        debugPrint('Google signOut after unlink failed: $e');
      }
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google signOut failed: $e');
    }
    try {
      await _auth?.signOut();
    } catch (e) {
      debugPrint('Firebase signOut failed: $e');
    }
    await signInAnonymouslyIfNeeded();
  }
}

extension UserExtensions on User {
  String get robustDisplayName {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!;
    }
    for (final info in providerData) {
      if (info.displayName != null && info.displayName!.trim().isNotEmpty) {
        return info.displayName!;
      }
    }
    return '';
  }

  String get robustEmail {
    if (email != null && email!.trim().isNotEmpty) {
      return email!;
    }
    for (final info in providerData) {
      if (info.email != null && info.email!.trim().isNotEmpty) {
        return info.email!;
      }
    }
    return '';
  }

  String? get robustPhotoUrl {
    if (photoURL != null && photoURL!.trim().isNotEmpty) {
      return photoURL;
    }
    for (final info in providerData) {
      if (info.photoURL != null && info.photoURL!.trim().isNotEmpty) {
        return info.photoURL;
      }
    }
    return null;
  }
}
