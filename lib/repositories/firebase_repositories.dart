import '../datasources/firebase_auth_datasource.dart';
import '../datasources/firestore_profile_datasource.dart';
import '../models/auth_account.dart';
import '../models/user.dart';
import 'auth_repository.dart';
import 'profile_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  const FirebaseAuthRepository(this._source);
  final FirebaseAuthDataSource _source;

  @override
  Stream<AuthAccount?> watchAccount() => _source.watchAccount();

  @override
  Future<AuthAccount> createAccount(String email, String password) =>
      _source.createAccount(email, password);

  @override
  Future<void> signIn(String email, String password) =>
      _source.signIn(email, password);

  @override
  Future<void> resetPassword(String email) => _source.resetPassword(email);

  @override
  Future<void> sendVerification() => _source.sendVerification();

  @override
  Future<void> refreshAccount() => _source.refreshAccount();

  @override
  Future<void> signOut() => _source.signOut();
}

class FirestoreProfileRepository implements ProfileRepository {
  const FirestoreProfileRepository(this._source);
  final FirestoreProfileDataSource _source;

  @override
  Stream<ClinicUser?> watchProfile(AuthAccount account) =>
      _source.watchProfile(account);

  @override
  Future<void> createPatient(AuthAccount account, String name) =>
      _source.createPatient(account, name);
}
