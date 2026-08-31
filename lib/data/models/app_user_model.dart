import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';

class AppUserModel {
  static AppUser fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      role: data['role'] as String? ?? 'cashier',
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  static Map<String, dynamic> toFirestore(AppUser user) {
    return {
      'name': user.name,
      'role': user.role,
      'isActive': user.isActive,
    };
  }
}
