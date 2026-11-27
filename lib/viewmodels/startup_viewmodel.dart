import 'package:flutter/foundation.dart';

import '../core/app_failure.dart';
import '../usecases/initialize_app.dart';

enum StartupStatus { idle, loading, ready, failed }

class StartupViewModel extends ChangeNotifier {
  StartupViewModel(this._initializeApp);

  final InitializeApp _initializeApp;
  StartupStatus _status = StartupStatus.idle;
  String? _error;
  bool _disposed = false;

  StartupStatus get status => _status;
  String? get error => _error;

  Future<void> start() async {
    if (_status == StartupStatus.loading || _status == StartupStatus.ready) {
      return;
    }
    _status = StartupStatus.loading;
    _error = null;
    notifyListeners();

    try {
      await _initializeApp();
      _status = StartupStatus.ready;
    } on AppFailure catch (failure) {
      _status = StartupStatus.failed;
      _error = failure.message;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      _status = StartupStatus.failed;
      _error = 'Ocurrió un problema al iniciar MediCitas.';
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
