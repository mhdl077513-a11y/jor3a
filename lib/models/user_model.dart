class UserModel {
  final String uid;
  final String? name;
  final String? email;
  final bool isGuest;

  UserModel({
    required this.uid,
    this.name,
    this.email,
    this.isGuest = false,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String documentId) {
    return UserModel(
      uid: documentId,
      name: data['name'],
      email: data['email'],
      isGuest: data['isGuest'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'isGuest': isGuest,
      'createdAt': DateTime.now().toUtc(),
    };
  }
}
