import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
      ? null
      : 'Enter a valid email address.';
}

String? authMessage(Object error) {
  if (error is GoogleSignInException) {
    if (error.code == GoogleSignInExceptionCode.canceled) return null;
    if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
      return 'Google sign-in is unavailable for this build.';
    }
    return 'Google sign-in could not finish. Try again.';
  }
  final code = error is FirebaseAuthException ? error.code : '';
  return switch (code) {
    'popup-closed-by-user' || 'cancelled-popup-request' => null,
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'That email and password did not match an account.',
    'email-already-in-use' =>
      'An account already uses this email. Sign in or reset your password.',
    'weak-password' => 'Choose a stronger password.',
    'network-request-failed' => 'Check your internet connection and try again.',
    'too-many-requests' => 'Too many attempts. Wait a moment and try again.',
    'user-disabled' => 'This account is unavailable.',
    'operation-not-allowed' || 'missing-google-id-token' =>
      'This sign-in method is unavailable for this build.',
    'account-exists-with-different-credential' => 'This email uses another sign-in method. Try signing in with your password.',
    'popup-blocked' =>
      'Allow pop-ups for this site and try Google sign-in again.',
    'user-token-expired' => 'Your session expired. Sign out and sign in again.',
    _ => 'Something went wrong. Please try again.',
  };
}
