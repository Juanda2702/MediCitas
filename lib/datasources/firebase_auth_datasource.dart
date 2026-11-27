import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_failure.dart';
import '../models/auth_account.dart';
import '../services/firebase_auth_errors.dart';

class FirebaseAuthDataSource {
  const FirebaseAuthDataSource();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  AuthAccount _account(User user) =>
      AuthAccount(user.uid, user.email ?? '', verified: user.emailVerified);

  User get _user =>
      _auth.currentUser ?? (throw const AppFailure('Vuelve a iniciar sesión.'));

  Stream<AuthAccount?> watchAccount() =>
      _auth.userChanges().map((user) => user == null ? null : _account(user));

  Future<AuthAccount> createAccount(String email, String password) =>
      _run(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        return _account(credential.user!);
      });

  Future<void> signIn(String email, String password) => _run(() async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  });

  Future<void> resetPassword(String email) => _run(() async {
    await _auth.setLanguageCode('es');
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  });

  Future<void> sendVerification() => _run(() async {
    await _auth.setLanguageCode('es');
    await _user.sendEmailVerification();
  });

  Future<void> refreshAccount() => _run(() async {
    try {
      await _user.reload();
      final user = _user;
      if (user.emailVerified) await user.getIdToken(true);
    } on FirebaseAuthException catch (error) {
      if (const {
        'user-disabled',
        'user-not-found',
        'user-token-expired',
        'invalid-user-token',
      }.contains(error.code)) {
        await _auth.signOut();
      }
      rethrow;
    }
  });

  Future<void> signOut() => _run(_auth.signOut);

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw authFailure(error);
    }
  }
}
