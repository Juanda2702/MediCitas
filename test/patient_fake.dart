import 'dart:async';

import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/models/appointment.dart';
import 'package:medicitas/models/doctor.dart';
import 'package:medicitas/models/schedule.dart';
import 'package:medicitas/repositories/patient_repository.dart';

class TestPatientRepository implements PatientRepository {
  TestPatientRepository({this.doctors = const [], this.schedules = const []});

  final List<Doctor> doctors;
  final List<Schedule> schedules;
  final appointments = <Appointment>[];
  final _citaChanges = StreamController<List<Appointment>>.broadcast();
  final _scheduleChanges = StreamController<List<Schedule>>.broadcast();
  final _occupied = <String, String>{};
  (String, String, String)? profileUpdate;
  int _sequence = 0;

  @override
  Stream<List<Doctor>> watchDoctors() => Stream.value(doctors);

  List<Schedule> _slots(String doctorId, DateTime from) => schedules
      .where((slot) => slot.doctorId == doctorId && slot.startsAt.isAfter(from))
      .map(
        (slot) => Schedule(
          id: slot.id,
          doctorId: slot.doctorId,
          startsAt: slot.startsAt,
          endsAt: slot.endsAt,
          appointmentId: _occupied['${slot.doctorId}/${slot.id}'],
        ),
      )
      .toList();

  @override
  Stream<List<Schedule>> watchSchedules(String doctorId, DateTime from) async* {
    yield _slots(doctorId, from);
    yield* _scheduleChanges.stream.map((_) => _slots(doctorId, from));
  }

  List<Appointment> _forPatient(String patientId) =>
      appointments.where((item) => item.patientId == patientId).toList();

  @override
  Stream<List<Appointment>> watchAppointments(String patientId) async* {
    yield _forPatient(patientId);
    yield* _citaChanges.stream.map((_) => _forPatient(patientId));
  }

  @override
  Future<void> reserve(
    String patientId,
    String doctorId,
    String scheduleId,
  ) async {
    final key = '$doctorId/$scheduleId';
    if (_occupied.containsKey(key)) throw const AppFailure('Horario ocupado.');
    final doctor = doctors.singleWhere((item) => item.id == doctorId);
    final slot = schedules.singleWhere(
      (item) => item.id == scheduleId && item.doctorId == doctorId,
    );
    final appointment = Appointment(
      id: 'cita-${_sequence++}',
      patientId: patientId,
      doctorId: doctorId,
      doctorName: doctor.name,
      specialty: doctor.specialty,
      scheduleId: slot.id,
      startsAt: slot.startsAt,
      endsAt: slot.endsAt,
      status: AppointmentStatus.reservada,
    );
    _occupied[key] = appointment.id;
    appointments.add(appointment);
    _citaChanges.add(appointments);
    _scheduleChanges.add(schedules);
  }

  @override
  Future<void> cancel(String patientId, String appointmentId) async {
    final index = appointments.indexWhere(
      (item) => item.id == appointmentId && item.patientId == patientId,
    );
    final item = index < 0 ? null : appointments[index];
    if (item == null || item.status != AppointmentStatus.reservada) {
      throw const AppFailure('La cita no se puede cancelar.');
    }
    appointments[index] = Appointment(
      id: item.id,
      patientId: item.patientId,
      doctorId: item.doctorId,
      doctorName: item.doctorName,
      specialty: item.specialty,
      scheduleId: item.scheduleId,
      startsAt: item.startsAt,
      endsAt: item.endsAt,
      status: AppointmentStatus.cancelada,
    );
    _occupied.remove('${item.doctorId}/${item.scheduleId}');
    _citaChanges.add(appointments);
    _scheduleChanges.add(schedules);
  }

  @override
  Future<void> updateProfile(
    String patientId,
    String name,
    String phone,
  ) async {
    profileUpdate = (patientId, name, phone);
  }

  Future<void> close() async {
    await _citaChanges.close();
    await _scheduleChanges.close();
  }
}
