class AppointmentModel {
  final String? id;
  final String title;
  final DateTime dateTime;
  final String location;
  final String notes;

  AppointmentModel({
    this.id,
    required this.title,
    required this.dateTime,
    required this.location,
    required this.notes,
  });

  factory AppointmentModel.fromMap(Map<String, dynamic> data, String documentId) {
    return AppointmentModel(
      id: documentId,
      title: data['title'] ?? '',
      dateTime: data['dateTime']?.toDate() ?? DateTime.now(),
      location: data['location'] ?? '',
      notes: data['notes'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'dateTime': dateTime,
      'location': location,
      'notes': notes,
      'createdAt': DateTime.now().toUtc(),
    };
  }
}
