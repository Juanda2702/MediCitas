enum UserRole { paciente, administrador }

class ClinicUser {
  const ClinicUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.active,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final bool active;
  final DateTime createdAt;
}
