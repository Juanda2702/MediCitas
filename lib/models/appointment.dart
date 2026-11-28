enum AppointmentStatus { reservada, cancelada, finalizada }

class Appointment {
  const Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.doctorName,
    required this.specialty,
    required this.scheduleId,
    required this.startsAt,
    required this.endsAt,
    required this.status,
  });

  final String id;
  final String patientId;
  final String doctorId;
  final String doctorName;
  final String specialty;
  final String scheduleId;
  final DateTime startsAt;
  final DateTime endsAt;
  final AppointmentStatus status;

  bool isUpcoming(DateTime now) =>
      status == AppointmentStatus.reservada && startsAt.isAfter(now);
}
