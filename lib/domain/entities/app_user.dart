import 'package:equatable/equatable.dart';

/// Application user with backend-controlled role.
///
/// Users CANNOT select their own role — it is assigned via
/// the users Firestore document (owner/admin controlled).
class AppUser extends Equatable {
  final String uid;
  final String name;
  final String role; // 'warehouse', 'cashier', 'owner'
  final bool isActive;

  const AppUser({
    required this.uid,
    required this.name,
    required this.role,
    required this.isActive,
  });

  bool get isWarehouse => role == 'warehouse';
  bool get isCashier => role == 'cashier';
  bool get isOwner => role == 'owner';

  AppUser copyWith({
    String? uid,
    String? name,
    String? role,
    bool? isActive,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [uid, name, role, isActive];
}
