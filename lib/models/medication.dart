class Medication {
  final String? id;
  final String name;
  final String dosage;
  final int frequency; // times per day
  final List<String> specificTimes; // e.g., ["08:00", "14:00"]
  final String duration; // e.g., "Weekly", "Monthly", "Continuous"
  final int remainingPills;
  final int totalPills;

  Medication({
    this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.specificTimes,
    required this.duration,
    required this.remainingPills,
    required this.totalPills,
  });

  factory Medication.fromMap(Map<String, dynamic> data, String documentId) {
    return Medication(
      id: documentId,
      name: data['name'] ?? '',
      dosage: data['dosage'] ?? '',
      frequency: data['frequency'] ?? 1,
      specificTimes: List<String>.from(data['specificTimes'] ?? []),
      duration: data['duration'] ?? 'Continuous',
      remainingPills: data['remainingPills'] ?? 0,
      totalPills: data['totalPills'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'specificTimes': specificTimes,
      'duration': duration,
      'remainingPills': remainingPills,
      'totalPills': totalPills,
      'createdAt': DateTime.now().toUtc(),
    };
  }
}
