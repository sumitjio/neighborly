import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/firebase/firebase_services.dart';

class FirebaseAuthSource {
  FirebaseAuthSource(this.auth, {required this.beforeSignOut});

  final FirebaseAuth auth;
  final Future<void> Function() beforeSignOut;
  Future<void>? _googleInitialization;

  static const _webClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const _iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      await auth.signInWithPopup(GoogleAuthProvider());
      return;
    }
    if (useFirebaseEmulators) {
      throw UnsupportedError(
        'Google emulator sign-in is available in the web client.',
      );
    }

    final google = GoogleSignIn.instance;
    _googleInitialization ??= google.initialize(
      clientId: _iosClientId.isEmpty ? null : _iosClientId,
      serverClientId: _webClientId.isEmpty ? null : _webClientId,
    );
    try {
      await _googleInitialization;
    } catch (_) {
      _googleInitialization = null;
      rethrow;
    }
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(code: 'missing-google-id-token');
    }
    await auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  Future<void> signOut() async {
    try {
      await beforeSignOut();
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Neighborly could not remove push registration.');
      }
    }
    await auth.signOut();
    if (!kIsWeb && _googleInitialization != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } on GoogleSignInException catch (error) {
        if (kDebugMode) debugPrint('Google session cleanup: ${error.code}');
      }
    }
  }
}
