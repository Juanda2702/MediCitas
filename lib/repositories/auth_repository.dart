import '../models/auth_account.dart';

abstract interface class AuthRepository {
  Stream<AuthAccount?> watchAccount();
  Future<AuthAccount> createAccount(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> resetPassword(String email);
  Future<void> sendVerification();
  Future<void> refreshAccount();
  Future<void> signOut();
}
