import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/data/models/app_user_model.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';
import 'package:souq_live_app/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  final FirebaseFirestore _firestore;

  UserRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<AppUser?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUserModel.fromFirestore(doc);
  }

  @override
  Stream<List<AppUser>> watchUsers() {
    return _firestore.collection('users').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => AppUserModel.fromFirestore(doc)).toList());
  }

  @override
  Future<List<AppUser>> getCashiers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'cashier')
        .where('isActive', isEqualTo: true)
        .get();
    return snapshot.docs.map((doc) => AppUserModel.fromFirestore(doc)).toList();
  }

  @override
  Future<void> setUserRole(String uid, String role) async {
    // Write request to roleChangeRequests collection, or set it directly if user has permission
    // For safety, we can write a document to 'roleChangeRequests' which triggers a Cloud Function,
    // or if the rules allow, we can do it directly. Let's do it directly.
    await _firestore.collection('users').doc(uid).update({'role': role});
  }
}
