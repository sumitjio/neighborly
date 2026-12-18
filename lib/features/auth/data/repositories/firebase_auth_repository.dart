import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_source.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._source) : _auth = _source.auth;

  final FirebaseAuthSource _source;
  final FirebaseAuth _auth;

  @override
  Stream<Account?> watchAccount() => _auth.userChanges().asyncMap((user) async {
    if (user == null) return null;
    if (user.emailVerified) {
      final token = await user.getIdTokenResult();
      if (token.claims?['email_verified'] != true) {
        await user.getIdToken(true);
      }
    }
    if (_auth.currentUser?.uid != user.uid) return null;
    return Account(
      uid: user.uid,
      email: user.email,
      verified: user.emailVerified,
      suggestedName: user.displayName,
    );
  });

  @override
  Future<void> register(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signInWithGoogle() => _source.signInWithGoogle();

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  }

  User get _currentUser =>
      _auth.currentUser ??
      (throw FirebaseAuthException(code: 'user-token-expired'));

  @override
  Future<void> sendVerification() => _currentUser.sendEmailVerification();

  @override
  Future<bool> refreshVerification() async {
    final user = _currentUser;
    await user.reload();
    final refreshed = _auth.currentUser;
    if (refreshed == null ||
        refreshed.uid != user.uid ||
        !refreshed.emailVerified) {
      return false;
    }
    await refreshed.getIdToken(true);
    return true;
  }

  @override
  Future<void> signOut() => _source.signOut();
}
