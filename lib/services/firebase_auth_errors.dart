import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_failure.dart';

AppFailure authFailure(FirebaseAuthException error) =>
    AppFailure(switch (error.code) {
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' ||
      'user-not-found' => 'El correo o la contraseña son incorrectos.',
      'invalid-email' => 'Escribe un correo válido.',
      'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
      'weak-password' => 'La contraseña no cumple los requisitos de seguridad.',
      'user-disabled' => 'Tu cuenta está deshabilitada.',
      'too-many-requests' =>
        'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
      'network-request-failed' => 'Revisa tu conexión e inténtalo de nuevo.',
      'operation-not-allowed' =>
        'El acceso con correo y contraseña no está habilitado.',
      'user-token-expired' ||
      'invalid-user-token' => 'Tu sesión caducó. Vuelve a iniciar sesión.',
      _ => 'No pudimos completar la solicitud. Inténtalo de nuevo.',
    });
