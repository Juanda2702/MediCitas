class AdminRecord {
  const AdminRecord(this.id, this.fields);
  final String id;
  final Map<String, dynamic> fields;
  String label(String key) => fields[key]?.toString() ?? '';
  DateTime date(String key) => fields[key] as DateTime;
}

enum AdminCollection { medicos, usuarios, citas, horarios }
