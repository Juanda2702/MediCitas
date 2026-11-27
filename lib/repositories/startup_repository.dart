import 'package:firebase_core/firebase_core.dart';

import '../core/app_failure.dart';
import '../datasources/firebase_startup_datasource.dart';

abstract interface class StartupRepository {
  Future<void> initialize();
}

class FirebaseStartupRepository implements StartupRepository {
  const FirebaseStartupRepository(this._source);

  final FirebaseStartupDataSource _source;

  @override
  Future<void> initialize() async {
    try {
      await _source.initialize();
    } on UnsupportedError {
      throw const AppFailure('MediCitas está configurada para Android.');
    } on FirebaseException {
      throw const AppFailure('No pudimos iniciar MediCitas. Intenta de nuevo.');
    }
  }
}
