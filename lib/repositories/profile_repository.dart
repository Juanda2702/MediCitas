import '../models/auth_account.dart';
import '../models/user.dart';

abstract interface class ProfileRepository {
  Stream<ClinicUser?> watchProfile(AuthAccount account);
  Future<void> createPatient(AuthAccount account, String name);
}
