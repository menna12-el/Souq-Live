import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/constants/app_config.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';
import 'package:souq_live_app/features/auth/login_screen.dart';
import 'package:souq_live_app/features/warehouse/presentation/warehouse_dashboard.dart';
import 'package:souq_live_app/features/cashier/presentation/cashier_dashboard.dart';
import 'package:souq_live_app/features/owner/presentation/owner_dashboard.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';

import 'package:souq_live_app/core/services/biometric_service.dart';
import 'package:souq_live_app/core/services/deep_link_service.dart';
import 'package:souq_live_app/features/products/presentation/product_details_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    return StreamBuilder<AppUser?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        debugPrint('AUTH_DEBUG: StreamBuilder rebuilt. connectionState=${snapshot.connectionState}, hasData=${snapshot.hasData}, hasError=${snapshot.hasError}');
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          String message = 'An error occurred while verifying your account.';
          if (error is PermissionDeniedException) {
            message = 'Access denied. You do not have permission to access the database.';
          } else if (error is NetworkException) {
            message = 'Network connection failed. Please check your internet connection.';
          } else if (error is NotFoundException) {
            message = 'Your user profile could not be found. Please contact an administrator.';
          } else if (error != null) {
            message = error.toString().replaceFirst(RegExp(r'^[A-Z_]+:\s*'), '');
          }

          return Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(AppDimensions.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 80,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: AppDimensions.xl),
                  Text(
                    'Authentication Error',
                    style: AppTypography.displayMedium.copyWith(color: AppColors.error),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    message,
                    style: AppTypography.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.xxxl),
                  ElevatedButton.icon(
                    onPressed: () => authService.signOut(),
                    icon: const Icon(Icons.logout),
                    label: const Text('Back to Login'),
                  ),
                ],
              ),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        // Validate user role matches the required app flavor role
        if (user.role != AppConfig.requiredRole) {
          return _AccessDeniedScreen(
            userRole: user.role,
            requiredRole: AppConfig.requiredRole,
            onLogout: () => authService.signOut(),
          );
        }

        if (!user.isActive) {
          return _AccessDeniedScreen(
            userRole: user.role,
            requiredRole: AppConfig.requiredRole,
            errorMessage: 'This account has been deactivated. Please contact administration.',
            onLogout: () => authService.signOut(),
          );
        }

        // Route to the correct Dashboard based on flavor, protected by BiometricGate
        Widget dashboard;
        switch (AppConfig.flavor) {
          case AppFlavor.warehouse:
            dashboard = const WarehouseDashboard();
            break;
          case AppFlavor.cashier:
            dashboard = const CashierDashboard();
            break;
          case AppFlavor.owner:
            dashboard = const OwnerDashboard();
            break;
        }

        return _BiometricGate(user: user, child: dashboard);
      },
    );
  }
}

class _BiometricGate extends StatefulWidget {
  final AppUser user;
  final Widget child;

  const _BiometricGate({required this.user, required this.child});

  @override
  State<_BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<_BiometricGate> {
  bool _isChecking = true;
  bool _isAuthenticated = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkAndPromptBiometrics();
  }

  Future<void> _checkAndPromptBiometrics() async {
    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    final bioService = context.read<BiometricService>();
    final isSupported = await bioService.isDeviceSupported();
    final isEnabled = await bioService.isBiometricEnabled();

    if (isSupported && isEnabled) {
      final success = await bioService.authenticate(
        localizedReason: 'Authenticate to access Souq Live',
      );
      if (mounted) {
        setState(() {
          _isChecking = false;
          _isAuthenticated = success;
          if (!success) {
            _errorMessage = 'Biometric authentication failed or was cancelled.';
          }
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isChecking = false;
          _isAuthenticated = true; // No biometrics required or unsupported
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_isAuthenticated) {
      final deepLinkService = context.read<DeepLinkService>();
      deepLinkService.onProductLink = (productId) {
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => ProductDetailsScreen(productId: productId),
            ),
          );
        }
      };

      WidgetsBinding.instance.addPostFrameCallback((_) {
        deepLinkService.consumePendingProductLink((productId) {
          if (mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ProductDetailsScreen(productId: productId),
              ),
            );
          }
        });
      });

      return widget.child;
    }

    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.fingerprint,
                size: 90,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppDimensions.xl),
              Text(
                isAr ? 'التحقق ببصمة الاصبع / الوجه' : 'Biometric Lock',
                style: AppTypography.displayMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.md),
              Text(
                isAr
                    ? 'يرجى تأكيد هويتك للوصول إلى التطبيق'
                    : 'Please authenticate using biometrics to access Souq Live.',
                style: AppTypography.bodyLarge,
                textAlign: TextAlign.center,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppDimensions.lg),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppColors.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppDimensions.xxxl),
              ElevatedButton.icon(
                onPressed: _checkAndPromptBiometrics,
                icon: const Icon(Icons.fingerprint),
                label: Text(isAr ? 'فتح التطبيق' : 'Unlock Application'),
              ),
              const SizedBox(height: AppDimensions.md),
              OutlinedButton.icon(
                onPressed: () {
                  context.read<AuthService>().signOut();
                },
                icon: const Icon(Icons.logout),
                label: Text(isAr ? 'تسجيل الخروج' : 'Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessDeniedScreen extends StatelessWidget {
  final String userRole;
  final String requiredRole;
  final String? errorMessage;
  final VoidCallback onLogout;

  const _AccessDeniedScreen({
    required this.userRole,
    required this.requiredRole,
    this.errorMessage,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.gpp_bad_outlined,
              size: 80,
              color: AppColors.error,
            ),
            const SizedBox(height: AppDimensions.xl),
            Text(
              'Access Denied',
              style: AppTypography.displayMedium.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              errorMessage ??
                  'Your account role ($userRole) is not authorized to access ${AppConfig.appName}. This application requires the $requiredRole role.',
              style: AppTypography.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xxxl),
            ElevatedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout),
              label: const String.fromEnvironment('FLAVOR') == 'owner' || requiredRole == 'owner' 
                  ? const Text('Sign Out') 
                  : const Text('Back to Login'),
            ),
          ],
        ),
      ),
    );
  }
}
