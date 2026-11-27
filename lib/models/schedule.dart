class Schedule {
  const Schedule({
    required this.doctorId,
    required this.startsAt,
    required this.endsAt,
  });

  final String doctorId;
  final DateTime startsAt;
  final DateTime endsAt;
}
