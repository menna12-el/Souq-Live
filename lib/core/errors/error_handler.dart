import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';

/// Centralized error handler that maps Firebase/platform errors to [AppException].
class ErrorHandler {
  ErrorHandler._();

  /// Converts any exception to an [AppException].
  static AppException handle(Object error) {
    if (error is AppException) return error;

    if (error is fb.FirebaseAuthException) {
      return _handleAuthError(error);
    }

    if (error is FirebaseException) {
      return _handleFirebaseError(error);
    }

    if (error is FormatException) {
      return ValidationException(
        field: 'input',
        validationMessage: 'Invalid format: ${error.message}',
      );
    }

    return FirestoreException(message: error.toString());
  }

  static AppException _handleAuthError(fb.FirebaseAuthException error) {
    switch (error.code) {
      case 'user-not-found':
        return const AuthException(message: 'No account found with this email.');
      case 'wrong-password':
        return const AuthException(message: 'Incorrect password.');
      case 'invalid-email':
        return const AuthException(message: 'Invalid email address.');
      case 'user-disabled':
        return const AuthException(message: 'This account has been disabled.');
      case 'too-many-requests':
        return const AuthException(message: 'Too many attempts. Please try again later.');
      case 'network-request-failed':
        return const NetworkException();
      case 'invalid-credential':
        return const AuthException(message: 'Invalid email or password.');
      default:
        return AuthException(message: error.message ?? 'Authentication failed.');
    }
  }

  static AppException _handleFirebaseError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return const PermissionDeniedException();
      case 'unavailable':
        return const NetworkException(message: 'Service temporarily unavailable. Please try again.');
      case 'not-found':
        return NotFoundException(entity: 'Document', entityId: error.message ?? 'unknown');
      case 'aborted':
        return const TransactionException();
      case 'cancelled':
        return const TransactionException(message: 'Operation was cancelled.');
      case 'deadline-exceeded':
        return const NetworkException(message: 'Request timed out. Please try again.');
      default:
        return FirestoreException(message: error.message ?? 'An error occurred.');
    }
  }

  /// Returns a user-friendly message for display.
  static String getUserMessage(Object error) {
    if (error is AppException) return error.message;
    return handle(error).message;
  }
}
