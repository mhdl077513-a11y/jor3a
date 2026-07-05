class LogModel {
  final String? id;
  final String medicationId;
  final DateTime scheduledTime;
  final DateTime? takenTime;
  final String status; // 'Taken', 'Skipped', 'Snoozed'
  final String? skipReason;

  LogModel({
    this.id,
    required this.medicationId,
    required this.scheduledTime,
    this.takenTime,
    required this.status,
    this.skipReason,
  });

  factory LogModel.fromMap(Map<String, dynamic> data, String documentId) {
    return LogModel(
      id: documentId,
      medicationId: data['medicationId'] ?? '',
      scheduledTime: data['scheduledTime']?.toDate() ?? DateTime.now(),
      takenTime: data['takenTime']?.toDate(),
      status: data['status'] ?? 'Skipped',
      skipReason: data['skipReason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'medicationId': medicationId,
      'scheduledTime': scheduledTime,
      'takenTime': takenTime,
      'status': status,
      'skipReason': skipReason,
      'createdAt': DateTime.now().toUtc(),
    };
  }
}
