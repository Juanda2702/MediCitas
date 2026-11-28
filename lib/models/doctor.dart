class Doctor {
  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    this.description = '',
    this.experience = '',
    this.featured = false,
    this.photoUrl,
    this.rating,
  });

  final String id;
  final String name;
  final String specialty;
  final String description;
  final String experience;
  final bool featured;
  final String? photoUrl;
  final double? rating;
}
