import '../firebase_options.dart';
import '../services/firebase_service.dart';

class FirebaseStartupDataSource {
  const FirebaseStartupDataSource(this._service);

  final FirebaseService _service;

  Future<void> initialize() async {
    await _service.initialize(DefaultFirebaseOptions.currentPlatform);
  }
}
