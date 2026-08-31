/// Souq Live Exception Hierarchy
///
/// All app exceptions extend [AppException] for centralized handling.
/// Never expose raw Firebase exceptions to users.
library;

abstract class AppException implements Exception {
  final String message;
  final String code;

  const AppException({required this.message, required this.code});

  @override
  String toString() => '$code: $message';
}

/// Authentication failed (invalid credentials, expired session, etc.)
class AuthException extends AppException {
  const AuthException({required super.message, super.code = 'AUTH_ERROR'});
}

/// User's role does not match the required app flavor role.
class UnauthorizedRoleException extends AppException {
  final String userRole;
  final String requiredRole;

  const UnauthorizedRoleException({
    required this.userRole,
    required this.requiredRole,
  }) : super(
          message: 'Access denied. Your role ($userRole) is not authorized for this application (requires $requiredRole).',
          code: 'UNAUTHORIZED_ROLE',
        );
}

/// Insufficient stock for checkout — preserves product context for UX.
class InsufficientStockException extends AppException {
  final String productId;
  final String productName;
  final int requested;
  final int available;

  const InsufficientStockException({
    required this.productId,
    required this.productName,
    required this.requested,
    required this.available,
  }) : super(
          message: '$productName: requested $requested but only $available available.',
          code: 'INSUFFICIENT_STOCK',
        );
}

/// Network connectivity issue.
class NetworkException extends AppException {
  const NetworkException({
    super.message = 'No internet connection. Please check your network.',
    super.code = 'NETWORK_ERROR',
  });
}

/// Firestore operation failed.
class FirestoreException extends AppException {
  const FirestoreException({
    required super.message,
    super.code = 'FIRESTORE_ERROR',
  });
}

/// Input validation failure.
class ValidationException extends AppException {
  final String field;

  const ValidationException({
    required this.field,
    required String validationMessage,
  }) : super(message: validationMessage, code: 'VALIDATION_ERROR');
}

/// Entity not found.
class NotFoundException extends AppException {
  final String entity;
  final String entityId;

  const NotFoundException({
    required this.entity,
    required this.entityId,
  }) : super(
          message: '$entity with ID $entityId was not found.',
          code: 'NOT_FOUND',
        );
}

/// Permission denied by Firestore security rules.
class PermissionDeniedException extends AppException {
  const PermissionDeniedException({
    super.message = 'You do not have permission to perform this action.',
    super.code = 'PERMISSION_DENIED',
  });
}

/// Cloud Function call failed.
class CloudFunctionException extends AppException {
  const CloudFunctionException({
    required super.message,
    super.code = 'CLOUD_FUNCTION_ERROR',
  });
}

/// Transaction failed after retries.
class TransactionException extends AppException {
  const TransactionException({
    super.message = 'Transaction failed. Please try again.',
    super.code = 'TRANSACTION_FAILED',
  });
}
