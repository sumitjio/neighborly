import '../entities/account.dart';

abstract interface class AuthRepository {
  Stream<Account?> watchAccount();
  Future<void> register(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> sendVerification();
  Future<bool> refreshVerification();
  Future<void> signOut();
}
