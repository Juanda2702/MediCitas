import 'package:flutter_test/flutter_test.dart';
import 'package:medicitas/core/app_failure.dart';
import 'package:medicitas/models/admin_record.dart';
import 'package:medicitas/usecases/validate_schedule.dart';

void main() {
  final now = DateTime(2030, 1, 1);
  final start = now.add(const Duration(hours: 10));
  final end = start.add(const Duration(minutes: 30));
  final existing = AdminRecord('slot', {'fecha': start, 'fin': end});
  test('Rechaza duplicados y superposiciones parciales o completas', () {
    for (final shift in [-29, 0, 29]) {
      final offset = Duration(minutes: shift);
      expect(
        () => validateSchedule(start.add(offset), end.add(offset), [
          existing,
        ], now),
        throwsA(isA<AppFailure>()),
      );
    }
    validateSchedule(end, end.add(const Duration(minutes: 15)), [
      existing,
    ], now);
  });
  test(
    'Exige fechas futuras, minutos completos y duración positiva y acotada',
    () {
      for (final (a, b) in [
        (now, end),
        (end, start),
        (start, start),
        (start.add(const Duration(seconds: 1)), end),
        (start, start.add(const Duration(hours: 25))),
      ]) {
        expect(
          () => validateSchedule(a, b, [], now),
          throwsA(isA<AppFailure>()),
        );
      }
    },
  );
}
