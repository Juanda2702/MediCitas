import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_failure.dart';
import '../models/auth_account.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import '../usecases/register_patient.dart';

class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this._auth, this._profiles)
    : _registerPatient = RegisterPatient(_auth, _profiles) {
    _authSubscription = _auth.watchAccount().listen(
      _accountChanged,
      onError: (Object error) {
        _authError = _errorMessage(error, 'No pudimos consultar tu sesión.');
        _accountChanged(null);
      },
    );
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final RegisterPatient _registerPatient;
  late final StreamSubscription<AuthAccount?> _authSubscription;
  StreamSubscription<ClinicUser?>? _profileSubscription;
  AuthAccount? _account;
  AuthAccount? _pendingAccount;
  bool _registering = false;
  bool _disposed = false;
  bool _initialized = false;
  bool _loadingProfile = false;
  bool _busy = false;
  bool _refreshingAccount = false;
  ClinicUser? _profile;
  String? _authError;
  String? _profileError;
  String? _notice;
  bool _noticeIsError = false;

  AuthAccount? get account => _account;
  bool get initialized => _initialized;
  bool get loadingProfile => _loadingProfile;
  bool get busy => _busy;
  bool get refreshingAccount => _refreshingAccount;
  ClinicUser? get profile => _profile;
  String? get authError => _authError;
  String? get profileError => _profileError;
  String? get notice => _notice;
  bool get noticeIsError => _noticeIsError;

  void _accountChanged(AuthAccount? account) {
    if (_registering) {
      _pendingAccount = account;
      return;
    }
    _initialized = true;
    if (_account != null && _account?.uid != account?.uid) {
      _notice = null;
      _noticeIsError = false;
    }
    final profileChanged =
        _account?.uid != account?.uid || _account?.email != account?.email;
    _account = account;
    if (profileChanged) _watchProfile();
    _publish();
  }

  void _watchProfile() {
    unawaited(_profileSubscription?.cancel());
    _profileSubscription = null;
    _profile = null;
    _profileError = null;
    final account = _account;
    _loadingProfile = account != null;
    if (account == null) return;

    _profileSubscription = _profiles
        .watchProfile(account)
        .listen(
          (profile) {
            _loadingProfile = false;
            _profile = profile;
            _profileError = switch (profile) {
              null => 'Tu cuenta no tiene un perfil. Contacta a la clínica.',
              ClinicUser(active: false) => 'Tu perfil está deshabilitado.',
              _
                  when profile.id != account.uid ||
                      profile.email != account.email =>
                'Tu perfil contiene datos inválidos.',
              _ => null,
            };
            _publish();
          },
          onError: (Object error) {
            _loadingProfile = false;
            _profile = null;
            _profileError = _errorMessage(
              error,
              'No pudimos consultar tu perfil.',
            );
            _publish();
          },
        );
  }

  void retryProfile() {
    if (_busy) return;
    _notice = null;
    _watchProfile();
    _publish();
  }

  Future<void> register(String name, String email, String password) async {
    if (_busy) return;
    _registering = true;
    try {
      await _run(
        () => _registerPatient(name, email, password),
        beforeFinish: () {
          _registering = false;
          final notice = _notice;
          final isError = _noticeIsError;
          if (_pendingAccount != null) _accountChanged(_pendingAccount);
          _pendingAccount = null;
          _notice = notice;
          _noticeIsError = isError;
        },
      );
    } finally {
      _registering = false;
    }
  }

  Future<void> signIn(String email, String password) => _run(() async {
    await _auth.signIn(email, password);
    _authError = null;
    return null;
  });

  Future<void> resetPassword(String email) => _run(() async {
    await _auth.resetPassword(email);
    return 'Si existe una cuenta con ese correo, recibirás un enlace de recuperación.';
  });

  Future<void> sendVerification() => _run(() async {
    await _auth.sendVerification();
    return 'Enviamos un correo de verificación a ${_account?.email}.';
  });

  Future<void> refreshAccount() {
    if (_busy) return Future.value();
    _refreshingAccount = true;
    return _run(() async {
      await _auth.refreshAccount();
      return _account?.verified == true
          ? null
          : 'Tu correo aún está pendiente de verificación.';
    }, beforeFinish: () => _refreshingAccount = false);
  }

  Future<void> signOut() => _run(() async {
    await _auth.signOut();
    return null;
  });

  void clearNotice() {
    if (_busy || _notice == null) return;
    _notice = null;
    _publish();
  }

  Future<void> _run(
    Future<String?> Function() operation, {
    VoidCallback? beforeFinish,
  }) async {
    if (_busy) return;
    _busy = true;
    _notice = null;
    _noticeIsError = false;
    _publish();
    try {
      _notice = await operation();
    } on Exception catch (error) {
      _notice = _errorMessage(error, 'No pudimos completar la solicitud.');
      _noticeIsError = true;
    } finally {
      if (!_disposed) {
        beforeFinish?.call();
        _busy = false;
        _publish();
      }
    }
  }

  String _errorMessage(Object error, String fallback) =>
      error is AppFailure ? error.message : fallback;

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_authSubscription.cancel());
    unawaited(_profileSubscription?.cancel());
    super.dispose();
  }
}
