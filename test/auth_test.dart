import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/core/form_validators.dart';
import 'package:medicitas/models/user.dart';
import 'package:medicitas/services/firebase_auth_errors.dart';
import 'package:medicitas/usecases/register_patient.dart';

import 'auth_fakes.dart';

void main() {
  test('Valida correo, nombre y contraseña de registro', () {
    expect(FormValidators.email(' correo@ejemplo.com '), isNull);
    expect(FormValidators.email('correo'), isNotNull);
    expect(FormValidators.name('   '), isNotNull);
    expect(
      FormValidators.password('        ', isRegistration: true),
      isNotNull,
    );
    expect(FormValidators.password('ejemplo123', isRegistration: true), isNull);
    expect(FormValidators.confirmation('otra', 'ejemplo123'), isNotNull);
  });

  test('Traduce errores de Firebase sin exponer detalles técnicos', () {
    final error = FirebaseAuthException(
      code: 'invalid-credential',
      message: 'raw',
    );
    expect(
      authFailure(error).message,
      'El correo o la contraseña son incorrectos.',
    );
    expect(
      authFailure(FirebaseAuthException(code: 'user-disabled')).message,
      'Tu cuenta está deshabilitada.',
    );
  });

  test(
    'Registra un paciente y envía la verificación tras crear el perfil',
    () async {
      final auth = TestAuth();
      final profiles = TestProfiles();
      addTearDown(auth.changes.close);
      addTearDown(profiles.changes.close);
      await RegisterPatient(auth, profiles)(
        'Persona de prueba',
        'persona@example.com',
        'ejemplo123',
      );
      final profile = profiles.profile!;
      expect(profile.id, auth.account!.uid);
      expect(profile.email, auth.account!.email);
      expect(profile.role, UserRole.paciente);
      expect(profile.active, isTrue);
      expect(profile.phone, isEmpty);
      expect(auth.verificationCount, 1);
    },
  );

  test('Un fallo de Firestore impide confirmar el registro', () async {
    final auth = TestAuth();
    final profiles = TestProfiles()
      ..writeError = const AppFailure('Error de prueba');
    addTearDown(auth.changes.close);
    addTearDown(profiles.changes.close);
    await expectLater(
      RegisterPatient(auth, profiles)(
        'Persona de prueba',
        'persona@example.com',
        'ejemplo123',
      ),
      throwsA(
        isA<AppFailure>().having(
          (error) => error.message,
          'mensaje',
          contains('no pudimos confirmar el perfil'),
        ),
      ),
    );
    expect(auth.account, isNotNull);
    expect(profiles.profile, isNull);
    expect(auth.verificationCount, 0);
  });

  test('Si falla el correo, el perfil queda disponible para reenviar la verificación', () async {
    final auth = TestAuth()
      ..verificationError = const AppFailure('Sin conexión');
    final profiles = TestProfiles();
    addTearDown(auth.changes.close);
    addTearDown(profiles.changes.close);
    await expectLater(
      RegisterPatient(auth, profiles)(
        'Persona de prueba',
        'persona@example.com',
        'ejemplo123',
      ),
      throwsA(
        isA<AppFailure>().having(
          (error) => error.message,
          'mensaje',
          contains('Puedes volver a enviarlo'),
        ),
      ),
    );
    expect(profiles.profile, isNotNull);
  });
}
