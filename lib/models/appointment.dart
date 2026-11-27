class Appointment {
  const Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.startsAt,
    required this.endsAt,
  });

  final String id;
  final String patientId;
  final String doctorId;
  final DateTime startsAt;
  final DateTime endsAt;
}
