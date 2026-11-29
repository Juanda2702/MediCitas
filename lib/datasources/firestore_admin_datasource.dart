import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/admin_record.dart';
import '../repositories/admin_repository.dart';
import '../usecases/validate_schedule.dart';
import '../core/app_failure.dart';

class FirestoreAdminDataSource implements AdminRepository {
  const FirestoreAdminDataSource();
  FirebaseFirestore get db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> slots(String doctor) =>
      db.collection('medicos').doc(doctor).collection('horarios');
  AdminRecord record(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
      AdminRecord(
        doc.id,
        doc.data().map((k, v) => MapEntry(k, v is Timestamp ? v.toDate() : v)),
      );
  @override
  Stream<List<AdminRecord>> watch(
    AdminCollection collection, {
    String? doctor,
  }) {
    Query<Map<String, dynamic>> query = collection == AdminCollection.horarios
        ? slots(doctor!)
        : db.collection(collection.name);
    if (collection == AdminCollection.usuarios) {
      query = query.where('rol', isEqualTo: 'paciente');
    }
    return query
        .snapshots(includeMetadataChanges: true)
        .where((snap) => !snap.metadata.hasPendingWrites)
        .map((snap) {
          if (snap.metadata.isFromCache) {
            throw const AppFailure(
              'Se requiere conexión para consultar el panel.',
            );
          }
          return snap.docs.map(record).toList();
        });
  }

  @override
  Future<void> saveDoctor(String? id, Map<String, dynamic> fields) async {
    final ref = db.collection('medicos').doc(id);
    if (id == null) {
      await ref.set(fields);
    } else {
      await ref.update(fields);
    }
  }

  @override
  Future<void> setActive(String patient, bool active) =>
      db.collection('usuarios').doc(patient).update({'activo': active});
  @override
  Future<void> changeSlot(
    String doctor,
    AdminRecord? original,
    DateTime? start,
    DateTime? end,
  ) async {
    final collection = slots(doctor);
    final revision = db.collection('agendas').doc(doctor);
    await db.runTransaction((tx) async {
      final version = (await tx.get(revision)).data()?['revision'] as int? ?? 0;
      final old = original == null ? null : collection.doc(original.id);
      if (old != null) {
        final data = (await tx.get(old)).data();
        if (data == null ||
            data['citaId'] != null ||
            data['fin'] != Timestamp.fromDate(original!.date('fin'))) {
          throw const AppFailure('El horario cambió o está ocupado.');
        }
        final history = await db
            .collection('citas')
            .where('medicoId', isEqualTo: doctor)
            .where('horario', isEqualTo: old.id)
            .limit(1)
            .get(const GetOptions(source: Source.server));
        if (history.docs.isNotEmpty) {
          throw const AppFailure('Este horario tiene citas asociadas.');
        }
      }
      if (start != null) {
        final ref = collection.doc(start.millisecondsSinceEpoch.toString());
        if (ref.id != old?.id && (await tx.get(ref)).exists) {
          throw const AppFailure('Ya existe ese horario.');
        }
        final existing = await collection
            .where('fin', isGreaterThan: Timestamp.fromDate(start))
            .get(const GetOptions(source: Source.server));
        validateSchedule(
          start,
          end!,
          existing.docs.where((d) => d.id != old?.id).map(record),
          DateTime.now(),
        );
        tx.set(ref, {
          'fecha': Timestamp.fromDate(start),
          'fin': Timestamp.fromDate(end),
          'citaId': null,
        });
        if (old != null && old.id != ref.id) tx.delete(old);
      } else {
        tx.delete(old!);
      }
      tx.set(revision, {'revision': version + 1});
    });
  }

  @override
  Future<void> transition(String appointment, bool cancel) async {
    final ref = db.collection('citas').doc(appointment);
    await db.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null || data['estado'] != 'reservada') {
        throw const AppFailure('La cita ya cambió de estado.');
      }
      final slot = slots(data['medicoId']).doc(data['horario']);
      if ((await tx.get(slot)).data()?['citaId'] != appointment) {
        throw const AppFailure('El horario no corresponde a la cita.');
      }
      final now = DateTime.now();
      if (cancel
          ? !(data['fecha'] as Timestamp).toDate().isAfter(now)
          : (data['fin'] as Timestamp).toDate().isAfter(now)) {
        throw const AppFailure('La fecha de la cita impide este cambio.');
      }
      tx.update(ref, {'estado': cancel ? 'cancelada' : 'finalizada'});
      if (cancel) tx.update(slot, {'citaId': null});
    });
  }
}
