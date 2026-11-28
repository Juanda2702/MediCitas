class Schedule {
  const Schedule({
    required this.id,
    required this.doctorId,
    required this.startsAt,
    required this.endsAt,
    this.appointmentId,
  });

  final String id;
  final String doctorId;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? appointmentId;
}
