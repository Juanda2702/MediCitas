import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/schedule.dart';

abstract interface class PatientRepository {
  Stream<List<Doctor>> watchDoctors();
  Stream<List<Schedule>> watchSchedules(String doctorId, DateTime from);
  Stream<List<Appointment>> watchAppointments(String patientId);
  Future<void> reserve(String patientId, String doctorId, String scheduleId);
  Future<void> cancel(String patientId, String appointmentId);
  Future<void> updateProfile(String patientId, String name, String phone);
}
