import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/app_failure.dart';
import '../models/auth_account.dart';
import '../models/user.dart';

class FirestoreProfileDataSource {
  const FirestoreProfileDataSource();

  DocumentReference<Map<String, dynamic>> _document(String uid) =>
      FirebaseFirestore.instance.collection('usuarios').doc(uid);

  Future<void> createPatient(AuthAccount account, String name) async {
    final reference = _document(account.uid);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      if ((await transaction.get(reference)).exists) {
        throw const AppFailure('Ya existe un perfil para esta cuenta.');
      }
      transaction.set(reference, {
        'uid': account.uid,
        'nombre': name,
        'correo': account.email,
        'telefono': '',
        'rol': UserRole.paciente.name,
        'activo': true,
        'fechaCreacion': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<ClinicUser?> watchProfile(AuthAccount account) =>
      _document(account.uid)
          .snapshots(includeMetadataChanges: true)
          .where((snapshot) => !snapshot.metadata.hasPendingWrites)
          .map((snapshot) {
            if (snapshot.metadata.isFromCache) {
              throw const AppFailure(
                'No pudimos confirmar tu perfil. Revisa tu conexión.',
              );
            }
            final data = snapshot.data();
            if (data == null) return null;
            final role = switch (data['rol']) {
              'paciente' => UserRole.paciente,
              'administrador' => UserRole.administrador,
              _ => throw const AppFailure(
                'Tu perfil tiene un rol desconocido.',
              ),
            };
            final name = data['nombre'];
            final phone = data['telefono'];
            final active = data['activo'];
            final createdAt = data['fechaCreacion'];
            if (data['uid'] != account.uid ||
                data['correo'] != account.email ||
                name is! String ||
                name.trim().isEmpty ||
                name.length > 120 ||
                phone is! String ||
                phone.length > 30 ||
                active is! bool ||
                createdAt is! Timestamp) {
              throw const AppFailure('Tu perfil contiene datos inválidos.');
            }
            return ClinicUser(
              id: account.uid,
              name: name,
              email: account.email,
              phone: phone,
              role: role,
              active: active,
              createdAt: createdAt.toDate(),
            );
          });
}
