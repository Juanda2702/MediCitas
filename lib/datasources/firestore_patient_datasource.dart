import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/app_failure.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/schedule.dart';

typedef _Data = Map<String, dynamic>;

class FirestorePatientDataSource {
  const FirestorePatientDataSource();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<_Data> get _doctors => _db.collection('medicos');
  CollectionReference<_Data> get _appointments => _db.collection('citas');

  DocumentReference<_Data> _profile(String uid) =>
      _db.collection('usuarios').doc(uid);
  CollectionReference<_Data> _slots(String doctorId) =>
      _doctors.doc(doctorId).collection('horarios');

  Stream<List<Doctor>> watchDoctors() => _doctors
      .where('activo', isEqualTo: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          final rating = data['valoracion'];
          return Doctor(
            id: doc.id,
            name: data['nombre'] as String,
            specialty: data['especialidad'] as String,
            description: data['descripcion'] as String? ?? '',
            experience: data['experiencia'] as String? ?? '',
            featured: data['destacado'] == true,
            photoUrl: data['fotoUrl'] as String?,
            rating: rating is num && rating >= 1 && rating <= 5
                ? rating.toDouble()
                : null,
          );
        }).toList(),
      );

  Stream<List<Schedule>> watchSchedules(String doctorId, DateTime from) =>
      _slots(doctorId)
          .where('fecha', isGreaterThan: Timestamp.fromDate(from))
          .snapshots()
          .map(
            (snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return Schedule(
                id: doc.id,
                doctorId: doctorId,
                startsAt: (data['fecha'] as Timestamp).toDate(),
                endsAt: (data['fin'] as Timestamp).toDate(),
                appointmentId: data['citaId'] as String?,
              );
            }).toList(),
          );

  Stream<List<Appointment>> watchAppointments(String patientId) => _appointments
      .where('pacienteId', isEqualTo: patientId)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return Appointment(
            id: doc.id,
            patientId: data['pacienteId'] as String,
            doctorId: data['medicoId'] as String,
            doctorName: data['medicoNombre'] as String,
            specialty: data['especialidad'] as String,
            scheduleId: data['horario'] as String,
            startsAt: (data['fecha'] as Timestamp).toDate(),
            endsAt: (data['fin'] as Timestamp).toDate(),
            status: AppointmentStatus.values.byName(data['estado'] as String),
          );
        }).toList(),
      );

  Future<void> reserve(
    String patientId,
    String doctorId,
    String scheduleId,
  ) async {
    final appointment = _appointments.doc();
    final slot = _slots(doctorId).doc(scheduleId);
    await _db.runTransaction((transaction) async {
      final patient = (await transaction.get(_profile(patientId))).data();
      final doctor = (await transaction.get(_doctors.doc(doctorId))).data();
      final schedule = (await transaction.get(slot)).data();
      final startsAt = schedule?['fecha'];
      final endsAt = schedule?['fin'];
      if (patient == null ||
          patient['activo'] != true ||
          patient['rol'] != 'paciente') {
        throw const AppFailure('Tu perfil no puede realizar reservas.');
      }
      if (doctor == null ||
          doctor['activo'] != true ||
          schedule == null ||
          schedule['citaId'] != null ||
          startsAt is! Timestamp ||
          endsAt is! Timestamp ||
          !startsAt.toDate().isAfter(DateTime.now()) ||
          !endsAt.toDate().isAfter(startsAt.toDate()) ||
          scheduleId != startsAt.millisecondsSinceEpoch.toString()) {
        throw const AppFailure('El horario ya no está disponible. Elige otro.');
      }
      transaction.set(appointment, {
        'id': appointment.id,
        'pacienteId': patientId,
        'medicoId': doctorId,
        'pacienteNombre': patient['nombre'],
        'medicoNombre': doctor['nombre'],
        'especialidad': doctor['especialidad'],
        'fecha': schedule['fecha'],
        'fin': schedule['fin'],
        'horario': scheduleId,
        'estado': 'reservada',
        'fechaCreacion': FieldValue.serverTimestamp(),
      });
      transaction.update(slot, {'citaId': appointment.id});
    });
  }

  Future<void> cancel(String patientId, String appointmentId) async {
    final appointment = _appointments.doc(appointmentId);
    await _db.runTransaction((transaction) async {
      final data = (await transaction.get(appointment)).data();
      if (data == null ||
          data['pacienteId'] != patientId ||
          data['estado'] != 'reservada' ||
          !(data['fecha'] as Timestamp).toDate().isAfter(DateTime.now())) {
        throw const AppFailure('La cita ya no se puede cancelar.');
      }
      final slot = _slots(data['medicoId'] as String)
          .doc(data['horario'] as String);
      final schedule = (await transaction.get(slot)).data();
      if (schedule?['citaId'] != appointmentId) {
        throw const AppFailure('No pudimos confirmar el horario de esta cita.');
      }
      transaction.update(appointment, {'estado': 'cancelada'});
      transaction.update(slot, {'citaId': null});
    });
  }

  Future<void> updateProfile(
    String patientId,
    String name,
    String phone,
  ) async {
    final reference = _profile(patientId);
    await _db.runTransaction((transaction) async {
      transaction.update(reference, {'nombre': name, 'telefono': phone});
    });
  }
}
