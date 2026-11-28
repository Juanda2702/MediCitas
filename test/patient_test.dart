import 'package:flutter_test/flutter_test.dart';
import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/models/appointment.dart';
import 'package:medicitas/models/doctor.dart';
import 'package:medicitas/models/schedule.dart';
import 'package:medicitas/usecases/manage_appointment.dart';
import 'package:medicitas/viewmodels/patient_viewmodel.dart';

import 'patient_fake.dart';

void main() {
  final now = DateTime.utc(2030, 5, 1);
  const doctor = Doctor(
    id: 'doctor-prueba',
    name: 'Profesional de prueba',
    specialty: 'Consulta general',
  );
  final slot = Schedule(
    id: 'horario-prueba',
    doctorId: doctor.id,
    startsAt: now.add(const Duration(hours: 1)),
    endsAt: now.add(const Duration(hours: 2)),
  );

  test('Rechaza horarios pasados, ocupados o de otro médico', () async {
    final repository = TestPatientRepository();
    addTearDown(repository.close);
    final manage = ManageAppointment(repository, now: () => now);
    for (final invalid in [
      Schedule(
        id: 'pasado',
        doctorId: doctor.id,
        startsAt: now,
        endsAt: slot.endsAt,
      ),
      Schedule(
        id: 'ajeno',
        doctorId: 'otro',
        startsAt: slot.startsAt,
        endsAt: slot.endsAt,
      ),
      Schedule(
        id: 'ocupado',
        doctorId: doctor.id,
        startsAt: slot.startsAt,
        endsAt: slot.endsAt,
        appointmentId: 'activa',
      ),
    ]) {
      await expectLater(
        manage.reserve('paciente', doctor, invalid),
        throwsA(isA<AppFailure>()),
      );
    }
    expect(repository.appointments, isEmpty);
  });

  test(
    'La reserva excluye duplicados y solo el titular puede cancelar',
    () async {
      final repository = TestPatientRepository(
        doctors: [doctor],
        schedules: [slot],
      );
      addTearDown(repository.close);
      final manage = ManageAppointment(repository, now: () => now);
      await manage.reserve('paciente-1', doctor, slot);
      final reserved = repository.appointments.single;
      for (final patient in ['paciente-1', 'paciente-2']) {
        await expectLater(
          manage.reserve(patient, doctor, slot),
          throwsA(isA<AppFailure>()),
        );
      }
      await expectLater(
        manage.cancel('paciente-2', reserved),
        throwsA(isA<AppFailure>()),
      );
      final later = ManageAppointment(repository, now: () => slot.startsAt);
      await expectLater(
        later.cancel('paciente-1', reserved),
        throwsA(isA<AppFailure>()),
      );
      expect(
        repository.appointments.single.status,
        AppointmentStatus.reservada,
      );
      await manage.cancel('paciente-1', reserved);
      expect(
        repository.appointments.single.status,
        AppointmentStatus.cancelada,
      );
      await manage.reserve('paciente-2', doctor, slot);
      final own = await repository.watchAppointments('paciente-2').first;
      expect(own.single.status, AppointmentStatus.reservada);
      expect(own.single.id, isNot(reserved.id));
    },
  );

  test('Valida y normaliza los únicos datos personales editables', () async {
    final repository = TestPatientRepository();
    final model = PatientViewModel(repository, 'paciente', now: () => now);
    addTearDown(() async {
      model.dispose();
      await repository.close();
    });
    expect(await model.saveProfile('Persona', 'incorrecto'), isFalse);
    expect(repository.profileUpdate, isNull);
    expect(await model.saveProfile(' Persona ', ' +52 555 000 0000 '), isTrue);
    expect(repository.profileUpdate, (
      'paciente',
      'Persona',
      '+52 555 000 0000',
    ));
  });
}
