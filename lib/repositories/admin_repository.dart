import '../models/admin_record.dart';

abstract interface class AdminRepository {
  Stream<List<AdminRecord>> watch(AdminCollection collection, {String? doctor});
  Future<void> saveDoctor(String? id, Map<String, dynamic> fields);
  Future<void> setActive(String patient, bool active);
  Future<void> changeSlot(
    String doctor,
    AdminRecord? original,
    DateTime? start,
    DateTime? end,
  );
  Future<void> transition(String appointment, bool cancel);
}
