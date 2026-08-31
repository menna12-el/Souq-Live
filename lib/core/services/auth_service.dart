import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';

class AuthService {
  final fb.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final StreamController<AppUser?> _userController = StreamController<AppUser?>.broadcast();
  StreamSubscription<fb.User?>? _authSubscription;

  // Cache the last emitted value so late subscribers (like a StreamBuilder
  // that hasn't finished mounting yet) don't miss an event that already
  // fired on a broadcast stream, which doesn't replay past events.
  AppUser? _lastValue;
  bool _hasValue = false;

  AuthService({
    fb.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? fb.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance {
    _init();
  }

  void _init() {
    debugPrint('AUTH_DEBUG: _init() called, subscribing to authStateChanges...');
    _authSubscription = _firebaseAuth.authStateChanges().listen(
      (fbUser) async {
        debugPrint('AUTH_DEBUG: authStateChanges fired. fbUser = ${fbUser?.uid}');
        if (fbUser == null) {
          debugPrint('AUTH_DEBUG: no user -> adding null to controller');
          _emit(null);
        } else {
          try {
            debugPrint('AUTH_DEBUG: fetching user details for ${fbUser.uid}...');
            final user = await _getUserDetails(fbUser.uid)
                .timeout(const Duration(seconds: 10));
            debugPrint('AUTH_DEBUG: got user details, role=${user.role}, isActive=${user.isActive}');
            _emit(user);
          } catch (e, st) {
            debugPrint('AUTH_DEBUG: ERROR fetching user details: $e');
            debugPrint('AUTH_DEBUG: stack: $st');
            _emit(null);
          }
        }
      },
      onError: (e) {
        debugPrint('AUTH_DEBUG: authStateChanges STREAM ERROR: $e');
        _emit(null);
      },
    );
  }

  void _emit(AppUser? user) {
    _lastValue = user;
    _hasValue = true;
    _userController.add(user);
  }

  // Replays the last known value to new listeners so a StreamBuilder that
  // subscribes slightly late (e.g. right after the widget tree finishes
  // building) doesn't get stuck waiting for an event that already happened
  // on the underlying broadcast stream.
  Stream<AppUser?> get authStateChanges async* {
    if (_hasValue) {
      debugPrint('AUTH_DEBUG: new listener -> replaying cached value immediately');
      yield _lastValue;
    }
    yield* _userController.stream;
  }

  Future<AppUser?> get currentUser async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null) return null;
    return _getUserDetails(fbUser.uid);
  }

  Future<AppUser> signIn(String email, String password, String requiredRole) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw const AuthException(message: 'Authentication failed. User is null.');
      }

      // Fetch user role from Firestore
      final appUser = await _getUserDetails(fbUser.uid);

      if (appUser.role != requiredRole) {
        // Sign out automatically if the role is incorrect for this app flavor
        await signOut();
        throw UnauthorizedRoleException(
          userRole: appUser.role,
          requiredRole: requiredRole,
        );
      }

      if (!appUser.isActive) {
        await signOut();
        throw const AuthException(message: 'This account has been deactivated.');
      }

      return appUser;
    } catch (e) {
      if (e is AppException) rethrow;
      throw _mapException(e);
    }
  }

  Future<void> signUp(String email, String password, String name, String role) async {
    fb.User? fbUser;
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      fbUser = credential.user;
    } catch (e) {
      throw _mapException(e);
    }

    if (fbUser != null) {
      try {
        await _firestore.collection('users').doc(fbUser.uid).set({
          'name': name.trim(),
          'role': role,
          'isActive': true,
        });
      } catch (e) {
        // If Firestore document setup fails, clean up the Firebase Auth account to prevent corrupt state
        try {
          await fbUser.delete();
        } catch (deleteError) {
          debugPrint('Failed to delete partially created user: $deleteError');
        }
        await _firebaseAuth.signOut();
        throw const AuthException(
          message: 'Account was authenticated, but database profile creation failed. Please try again.',
          code: 'PROFILE_SETUP_FAILED',
        );
      }
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }

  Future<AppUser> _getUserDetails(String uid) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));

      if (!doc.exists) {
        throw NotFoundException(entity: 'User Profile', entityId: uid);
      }

      final data = doc.data()!;
      return AppUser(
        uid: doc.id,
        name: data['name'] as String? ?? 'User',
        role: data['role'] as String? ?? 'cashier',
        isActive: data['isActive'] as bool? ?? true,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw _mapException(e);
    }
  }

  AppException _mapException(Object e) {
    if (e is fb.FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return const AuthException(message: 'The email address is already in use by another account.', code: 'EMAIL_ALREADY_IN_USE');
        case 'invalid-email':
          return const AuthException(message: 'The email address is invalid.', code: 'INVALID_EMAIL');
        case 'weak-password':
          return const AuthException(message: 'The password is too weak. Must be at least 6 characters.', code: 'WEAK_PASSWORD');
        case 'user-not-found':
          return const AuthException(message: 'No account found with this email.', code: 'USER_NOT_FOUND');
        case 'wrong-password':
          return const AuthException(message: 'Incorrect password.', code: 'WRONG_PASSWORD');
        case 'invalid-credential':
          return const AuthException(message: 'Invalid email or password.', code: 'INVALID_CREDENTIAL');
        case 'user-disabled':
          return const AuthException(message: 'This account has been disabled.', code: 'USER_DISABLED');
        case 'too-many-requests':
          return const AuthException(message: 'Too many login attempts. Please try again later.', code: 'TOO_MANY_REQUESTS');
        case 'network-request-failed':
          return const NetworkException(message: 'Network connection failed. Please check your internet.');
        default:
          return AuthException(message: e.message ?? 'An unknown authentication error occurred.', code: e.code);
      }
    } else if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return const PermissionDeniedException(message: 'Access denied. Insufficient database permissions.');
      }
      return FirestoreException(message: e.message ?? 'Database operation failed.', code: e.code);
    } else if (e is TimeoutException) {
      return const NetworkException(message: 'Database query timed out. Please check your connection.');
    }
    return FirestoreException(message: e.toString());
  }

  void dispose() {
    _authSubscription?.cancel();
    _userController.close();
  }
}
