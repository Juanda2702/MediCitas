import 'dart:async';

import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/models/auth_account.dart';
import 'package:medicitas/models/user.dart';
import 'package:medicitas/repositories/auth_repository.dart';
import 'package:medicitas/repositories/profile_repository.dart';

class TestAuth implements AuthRepository {
  TestAuth({this.account});

  final changes = StreamController<AuthAccount?>.broadcast();
  AuthAccount? account;
  AppFailure? signInError;
  AppFailure? verificationError;
  String? resetEmail;
  int verificationCount = 0;
  int registrations = 0;

  void changeAccount(AuthAccount? value) {
    account = value;
    changes.add(value);
  }

  @override
  Stream<AuthAccount?> watchAccount() async* {
    yield account;
    yield* changes.stream;
  }

  @override
  Future<AuthAccount> createAccount(String email, String password) async {
    registrations++;
    final created = AuthAccount('test-uid', email, verified: false);
    changeAccount(created);
    return created;
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (signInError case final error?) throw error;
    changeAccount(AuthAccount('test-uid', email, verified: true));
  }

  @override
  Future<void> resetPassword(String email) async => resetEmail = email;

  @override
  Future<void> sendVerification() async {
    if (verificationError case final error?) throw error;
    verificationCount++;
  }

  @override
  Future<void> refreshAccount() async {
    final current = account!;
    changeAccount(AuthAccount(current.uid, current.email, verified: true));
  }

  @override
  Future<void> signOut() async => changeAccount(null);
}

class TestProfiles implements ProfileRepository {
  TestProfiles({this.profile, this.readError});

  ClinicUser? profile;
  AppFailure? readError;
  AppFailure? writeError;
  final changes = StreamController<ClinicUser?>.broadcast();

  @override
  Stream<ClinicUser?> watchProfile(AuthAccount account) async* {
    if (readError case final error?) throw error;
    yield profile;
    yield* changes.stream;
  }

  @override
  Future<void> createPatient(AuthAccount account, String name) async {
    if (writeError case final error?) throw error;
    profile = testProfile(account, name: name);
    changes.add(profile);
  }
}

ClinicUser testProfile(
  AuthAccount account, {
  String name = 'Persona de prueba',
  UserRole role = UserRole.paciente,
  bool active = true,
}) => ClinicUser(
  id: account.uid,
  name: name,
  email: account.email,
  phone: '',
  role: role,
  active: active,
  createdAt: DateTime.utc(2026),
);
