import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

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

  Stream<User?> get authStateChanges => _auth?.userChanges() ?? const Stream.empty();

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

  Future<void> linkWithGoogle() async {
    if (_auth == null) return;
    if (currentUser == null) {
      await signInAnonymouslyIfNeeded();
    }

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // The user canceled the sign-in
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Link the credential to the current anonymous account
      final userCredential = await currentUser!.linkWithCredential(credential);
      
      // Update the user profile if needed
      if (userCredential.user != null) {
        if (userCredential.user!.displayName == null || userCredential.user!.displayName!.isEmpty) {
          await userCredential.user!.updateDisplayName(googleUser.displayName);
        }
        await userCredential.user!.reload();
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use') {
        // If the Google account is already linked to another Firebase account,
        // we might want to sign them in with that credential instead of linking.
        final GoogleSignInAccount? googleUser = _googleSignIn.currentUser;
        if (googleUser != null) {
          final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
          final AuthCredential credential = GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          );
          await _auth.signInWithCredential(credential);
        }
      } else {
        rethrow;
      }
    }
  }

  Future<void> unlinkGoogle() async {
    if (currentUser != null) {
      // Find the Google provider ID
      final googleProviderInfo = currentUser!.providerData.where((info) => info.providerId == 'google.com').firstOrNull;
      
      if (googleProviderInfo != null) {
        await currentUser!.unlink('google.com');
        await _googleSignIn.signOut();
      }
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth?.signOut();
    // After sign out, we usually want to immediately sign in anonymously again 
    // to maintain the "local-first" offline requirement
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
