abstract final class FormValidators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Escribe tu nombre.';
    if (value.trim().length > 120) return 'Usa hasta 120 caracteres.';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Escribe tu correo electrónico.';
    if (email.length > 254 || !_emailPattern.hasMatch(email)) {
      return 'Escribe un correo válido.';
    }
    return null;
  }

  static String? password(String? value, {bool isRegistration = false}) {
    if (value == null || value.isEmpty) return 'Escribe tu contraseña.';
    if (isRegistration && (value.length < 8 || value.trim().isEmpty)) {
      return 'Usa al menos 8 caracteres y evita una contraseña de solo espacios.';
    }
    return null;
  }

  static String? confirmation(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirma tu contraseña.';
    if (value != password) return 'Las contraseñas no coinciden.';
    return null;
  }
}
