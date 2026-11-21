import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/appointment.dart';
import 'appointment_repository.dart';

class FirestoreAppointmentRepository implements AppointmentRepository {
  FirestoreAppointmentRepository({FirebaseFirestore? firestore})
      : _collection = (firestore ?? FirebaseFirestore.instance)
            .collection('appointments');

  final CollectionReference<Map<String, dynamic>> _collection;

  @override
  String get backendLabel => 'Cloud Firestore';

  @override
  Future<Appointment> insert(Appointment appointment) async {
    final DocumentReference<Map<String, dynamic>> created =
        await _collection.add(appointment.toMap());
    return appointment.copyWith(id: created.id);
  }

  @override
  Future<void> update(Appointment appointment) async {
    if (appointment.id.isEmpty) {
      throw ArgumentError('An appointment with no id cannot be updated.');
    }
    await _collection.doc(appointment.id).update(appointment.toMap());
  }

  @override
  Future<void> delete(String id) async {
    await _collection.doc(id).delete();
  }

  @override
  Future<List<Appointment>> fetchAll() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await _collection.orderBy('createdAt', descending: true).get();

    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            Appointment.fromMap(doc.id, doc.data()))
        .toList();
  }
}
