import '../core/app_failure.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

class RegisterPatient {
  const RegisterPatient(this._auth, this._profiles);

  final AuthRepository _auth;
  final ProfileRepository _profiles;

  Future<String> call(String name, String email, String password) async {
    final account = await _auth.createAccount(email, password);
    try {
      await _profiles.createPatient(account, name);
    } on Exception {
      throw const AppFailure(
        'Se creó tu cuenta, pero no pudimos confirmar el perfil. '
        'Reintenta la consulta del perfil o contacta a la clínica.',
      );
    }
    try {
      await _auth.sendVerification();
      return 'Enviamos un correo de verificación a ${account.email}.';
    } on Exception {
      throw const AppFailure(
        'Tu perfil está listo. No pudimos enviar el correo de verificación. '
        'Puedes volver a enviarlo.',
      );
    }
  }
}
