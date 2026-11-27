import 'package:flutter/foundation.dart';

class AuthFormViewModel extends ChangeNotifier {
  String? _message;
  String? get message => _message;

  void showUnavailable(String message) {
    _message = message;
    notifyListeners();
  }

  void clearMessage() {
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }
}
