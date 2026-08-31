import 'package:souq_live_app/domain/entities/app_user.dart';

abstract class UserRepository {
  Future<AppUser?> getUser(String uid);
  Stream<List<AppUser>> watchUsers();
  Future<List<AppUser>> getCashiers();
  Future<void> setUserRole(String uid, String role);
}
