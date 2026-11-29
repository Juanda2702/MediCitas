import '../core/app_failure.dart';
import '../models/admin_record.dart';

void validateSchedule(
  DateTime start,
  DateTime end,
  Iterable<AdminRecord> others,
  DateTime now,
) {
  if (!start.isAfter(now) ||
      !end.isAfter(start) ||
      end.difference(start) > const Duration(hours: 24) ||
      [
        start,
        end,
      ].any((t) => t.second != 0 || t.millisecond != 0 || t.microsecond != 0)) {
    throw const AppFailure(
      'Elige un horario futuro de entre 1 minuto y 24 horas.',
    );
  }
  if (others.any(
    (s) => s.date('fecha').isBefore(end) && s.date('fin').isAfter(start),
  )) {
    throw const AppFailure('El horario se superpone con otra consulta.');
  }
}
