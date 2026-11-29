import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_failure.dart';
import '../models/admin_record.dart';
import '../repositories/admin_repository.dart';

class AdminViewModel extends ChangeNotifier {
  AdminViewModel(this.repository) {
    for (final c in [
      AdminCollection.medicos,
      AdminCollection.usuarios,
      AdminCollection.citas,
    ]) {
      observe(c);
    }
  }
  final AdminRepository repository;
  final data = <AdminCollection, List<AdminRecord>>{};
  final errors = <AdminCollection, String>{};
  final subscriptions =
      <AdminCollection, StreamSubscription<List<AdminRecord>>>{};
  String? doctor;
  bool busy = false, disposed = false;
  String? message;
  bool messageIsError = false;
  void observe(AdminCollection collection) {
    subscriptions.remove(collection)?.cancel();
    data.remove(collection);
    errors.remove(collection);
    subscriptions[collection] = repository
        .watch(collection, doctor: doctor)
        .listen(
          (rows) {
            data[collection] = rows;
            errors.remove(collection);
            notifyListeners();
          },
          onError: (Object e) {
            data.remove(collection);
            errors[collection] = 'No pudimos consultar los datos.';
            notifyListeners();
          },
        );
  }

  void selectDoctor(String id) {
    doctor = id;
    observe(AdminCollection.horarios);
    notifyListeners();
  }

  Future<bool> run(Future<void> Function() operation) async {
    if (busy) return false;
    busy = true;
    message = null;
    messageIsError = false;
    notifyListeners();
    try {
      await operation();
      message = 'Cambios guardados.';
      return true;
    } catch (e) {
      messageIsError = true;
      message = e is AppFailure
          ? e.message
          : 'No se pudo guardar. Revisa la conexión y los permisos.';
      return false;
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    disposed = true;
    for (final sub in subscriptions.values) {
      sub.cancel();
    }
    super.dispose();
  }
}
