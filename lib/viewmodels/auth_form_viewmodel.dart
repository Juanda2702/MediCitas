import 'package:flutter/foundation.dart';

import '../core/form_validators.dart';
import 'session_viewmodel.dart';

enum AuthMode { signIn, register, resetPassword }

class AuthFormViewModel extends ChangeNotifier {
  AuthFormViewModel(this._session);

  final SessionViewModel _session;
  bool _submitted = false;
  bool get submitted => _submitted;

  void markSubmitted() {
    if (_submitted) return;
    _submitted = true;
    notifyListeners();
  }

  Future<void> submit(
    AuthMode mode, {
    required String name,
    required String email,
    required String password,
    required String confirmation,
  }) async {
    if (FormValidators.email(email) != null) return;
    switch (mode) {
      case AuthMode.signIn:
        if (FormValidators.password(password) != null) return;
        await _session.signIn(email.trim(), password);
      case AuthMode.register:
        if (FormValidators.name(name) != null ||
            FormValidators.password(password, isRegistration: true) != null ||
            FormValidators.confirmation(confirmation, password) != null) {
          return;
        }
        await _session.register(name.trim(), email.trim(), password);
      case AuthMode.resetPassword:
        await _session.resetPassword(email.trim());
    }
  }
}
