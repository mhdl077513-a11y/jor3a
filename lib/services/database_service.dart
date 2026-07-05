import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/medication.dart';
import '../models/appointment_model.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  final CollectionReference _userCollection = FirebaseFirestore.instance.collection('users');

  // Update user data
  Future<void> updateUserData(UserModel user) async {
    return await _userCollection.doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  // Get user data
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _userCollection.doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      print(e.toString());
      return null;
    }
  }

  // Get medications stream
  Stream<List<Medication>> getMedications(String uid) {
    return _userCollection
        .doc(uid)
        .collection('medications')
        .snapshots()
        .map(_medicationListFromSnapshot);
  }

  // Medication list from snapshot
  List<Medication> _medicationListFromSnapshot(QuerySnapshot snapshot) {
    return snapshot.docs.map((doc) {
      return Medication.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // Add medication
  Future<void> addMedication(String uid, Medication medication) async {
    await _userCollection
        .doc(uid)
        .collection('medications')
        .add(medication.toMap());
  }

  // Update medication (e.g. remaining pills)
  Future<void> updateMedication(String uid, Medication medication) async {
    if (medication.id != null) {
      await _userCollection
          .doc(uid)
          .collection('medications')
          .doc(medication.id)
          .update(medication.toMap());
    }
  }

  // Log medication action
  Future<void> logMedicationAction(String uid, String medicationId, String status) async {
    await _userCollection
        .doc(uid)
        .collection('logs')
        .add({
      'medicationId': medicationId,
      'scheduledTime': DateTime.now(), // Approximate for MVP
      'takenTime': status == 'Taken' ? DateTime.now() : null,
      'status': status,
      'createdAt': DateTime.now().toUtc(),
    });
  }

  // Get logs for compliance
  Stream<List<Map<String, dynamic>>> getLogs(String uid) {
    return _userCollection
        .doc(uid)
        .collection('logs')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList());
  }

  // Add Appointment
  Future<void> addAppointment(String uid, AppointmentModel appointment) async {
    await _userCollection
        .doc(uid)
        .collection('appointments')
        .add(appointment.toMap());
  }

  // Get Appointments stream
  Stream<List<AppointmentModel>> getAppointments(String uid) {
    return _userCollection
        .doc(uid)
        .collection('appointments')
        .orderBy('dateTime')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => AppointmentModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList());
  }
}
