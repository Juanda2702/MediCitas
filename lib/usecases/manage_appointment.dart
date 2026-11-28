import '../core/app_failure.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/schedule.dart';
import '../repositories/patient_repository.dart';

class ManageAppointment {
  const ManageAppointment(this._repository, {this.now = DateTime.now});

  final PatientRepository _repository;
  final DateTime Function() now;

  Future<void> reserve(
    String patientId,
    Doctor doctor,
    Schedule schedule,
  ) async {
    if (schedule.doctorId != doctor.id ||
        schedule.appointmentId != null ||
        !schedule.startsAt.isAfter(now()) ||
        !schedule.endsAt.isAfter(schedule.startsAt)) {
      throw const AppFailure('Este horario ya no está disponible.');
    }
    await _repository.reserve(patientId, doctor.id, schedule.id);
  }

  Future<void> cancel(String patientId, Appointment appointment) async {
    if (appointment.patientId != patientId || !appointment.isUpcoming(now())) {
      throw const AppFailure(
        'Solo puedes cancelar tus citas próximas reservadas.',
      );
    }
    await _repository.cancel(patientId, appointment.id);
  }
}
