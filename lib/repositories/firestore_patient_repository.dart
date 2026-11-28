import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/app_failure.dart';
import '../datasources/firestore_patient_datasource.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/schedule.dart';
import 'patient_repository.dart';

class FirestorePatientRepository implements PatientRepository {
  const FirestorePatientRepository(this._source);

  final FirestorePatientDataSource _source;

  @override
  Stream<List<Doctor>> watchDoctors() => _source.watchDoctors();

  @override
  Stream<List<Schedule>> watchSchedules(String doctorId, DateTime from) =>
      _source.watchSchedules(doctorId, from);

  @override
  Stream<List<Appointment>> watchAppointments(String patientId) =>
      _source.watchAppointments(patientId);

  @override
  Future<void> reserve(String patientId, String doctorId, String scheduleId) =>
      _write(() => _source.reserve(patientId, doctorId, scheduleId));

  @override
  Future<void> cancel(String patientId, String appointmentId) =>
      _write(() => _source.cancel(patientId, appointmentId));

  @override
  Future<void> updateProfile(String patientId, String name, String phone) =>
      _write(() => _source.updateProfile(patientId, name, phone));

  Future<void> _write(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (error) {
      throw AppFailure(switch (error.code) {
        'permission-denied' =>
          'La operación ya no está disponible o tu cuenta no tiene permiso.',
        'unavailable' ||
        'deadline-exceeded' => 'Revisa tu conexión y vuelve a intentarlo.',
        'aborted' =>
          'Los datos cambiaron. Actualiza la selección e inténtalo de nuevo.',
        _ => 'No pudimos guardar los cambios. Inténtalo de nuevo.',
      });
    }
  }
}
