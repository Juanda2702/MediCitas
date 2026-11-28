import 'package:flutter/widgets.dart';

import 'core/medicitas_app.dart';
import 'datasources/firebase_auth_datasource.dart';
import 'datasources/firebase_startup_datasource.dart';
import 'datasources/firestore_profile_datasource.dart';
import 'datasources/firestore_patient_datasource.dart';
import 'repositories/firebase_repositories.dart';
import 'repositories/firestore_patient_repository.dart';
import 'repositories/startup_repository.dart';
import 'services/firebase_service.dart';
import 'usecases/initialize_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MediCitasApp(
      initializeApp: InitializeApp(
        FirebaseStartupRepository(FirebaseStartupDataSource(FirebaseService())),
      ),
      auth: FirebaseAuthRepository(FirebaseAuthDataSource()),
      profiles: FirestoreProfileRepository(FirestoreProfileDataSource()),
      patient: FirestorePatientRepository(FirestorePatientDataSource()),
    ),
  );
}
