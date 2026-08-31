import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:souq_live_app/core/constants/app_config.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/core/services/biometric_service.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/validators.dart';
import 'package:souq_live_app/core/localization/app_localizations.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isRegisterMode = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  bool _canCheckBiometrics = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    try {
      final bioService = context.read<BiometricService>();
      final canCheck = await bioService.isDeviceSupported();
      if (mounted) {
        setState(() {
          _canCheckBiometrics = canCheck;
        });
      }
    } catch (e) {
      debugPrint('Biometrics check error: $e');
    }
  }

  Future<void> _handleBiometricAuth() async {
    final localizations = AppLocalizations.of(context);
    final bioService = context.read<BiometricService>();
    final isEnabled = await bioService.isBiometricEnabled();

    if (!isEnabled) {
      // Enable biometric login and test auth
      final authenticated = await bioService.authenticate(
        localizedReason: localizations?.translate('authenticateToLogin') ?? 'Authenticate to access Souq Live',
      );
      if (authenticated) {
        await bioService.setBiometricEnabled(true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Biometric login enabled successfully!'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else if (mounted) {
        setState(() {
          _errorMessage = localizations?.translate('biometricFailed') ?? 'Biometric authentication failed or was cancelled.';
        });
      }
      return;
    }

    final authenticated = await bioService.authenticate(
      localizedReason: localizations?.translate('authenticateToLogin') ?? 'Authenticate to access Souq Live',
    );

    if (authenticated) {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        if (mounted) {
          // Refresh state
          context.read<AuthService>().signOut();
        }
      } else if (mounted) {
        setState(() {
          _errorMessage = localizations?.translate('enterDetails') ?? 'Please sign in with email & password first to link biometrics.';
        });
      }
    } else if (mounted) {
      setState(() {
        _errorMessage = localizations?.translate('biometricFailed') ?? 'Biometric authentication failed or was cancelled.';
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authService = context.read<AuthService>();
      await authService.signIn(
        _emailController.text.trim(),
        _passwordController.text,
        AppConfig.requiredRole,
      );

      if (mounted && _canCheckBiometrics) {
        final bioService = context.read<BiometricService>();
        final isEnabled = await bioService.isBiometricEnabled();
        if (!isEnabled) {
          await bioService.setBiometricEnabled(true);
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst(RegExp(r'^[A-Z_]+:\s*'), '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authService = context.read<AuthService>();
      await authService.signUp(
        _emailController.text.trim(),
        _passwordController.text,
        _nameController.text.trim(),
        AppConfig.requiredRole,
      );
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst(RegExp(r'^[A-Z_]+:\s*'), '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    final textWelcome = _isRegisterMode
        ? (isAr ? 'إنشاء حساب جديد' : 'Create New Account')
        : localizations.translate('welcomeBack');

    final textDetails = _isRegisterMode
        ? (isAr ? 'أدخل البيانات المطلوبة للمتابعة' : 'Enter the required details to continue')
        : localizations.translate('enterDetails');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.xxl),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Official Brand Logo
                  Center(
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 110,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.storefront_rounded,
                        size: 80,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    localizations.translate('appName'),
                    textAlign: TextAlign.center,
                    style: AppTypography.displayMedium.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    AppConfig.appName,
                    textAlign: TextAlign.center,
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xxxl),
                  Text(
                    textWelcome,
                    style: AppTypography.headlineMedium,
                    textAlign: isAr ? TextAlign.right : TextAlign.left,
                  ),
                  Text(
                    textDetails,
                    style: AppTypography.bodySmall,
                    textAlign: isAr ? TextAlign.right : TextAlign.left,
                  ),
                  const SizedBox(height: AppDimensions.xl),

                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        border: Border.all(color: AppColors.error),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.lg),
                  ],

                  // Name Field (Register Mode only)
                  if (_isRegisterMode) ...[
                    TextFormField(
                      controller: _nameController,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      inputFormatters: [
                        FilteringTextInputFormatter.singleLineFormatter,
                      ],
                      decoration: InputDecoration(
                        labelText: isAr ? 'الاسم بالكامل' : 'Full Name',
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      validator: (val) => Validators.validateRequired(val, isAr ? 'الاسم بالكامل' : 'Full Name'),
                    ),
                    const SizedBox(height: AppDimensions.lg),
                  ],

                  // Email Field — only allow valid email characters
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    enableSuggestions: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9@._+\-]')),
                    ],
                    decoration: InputDecoration(
                      labelText: localizations.translate('email'),
                      prefixIcon: const Icon(Icons.email_outlined),
                      hintText: 'example@email.com',
                    ),
                    validator: Validators.validateEmail,
                  ),
                  const SizedBox(height: AppDimensions.lg),

                  // Password Field — no whitespace allowed
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    autocorrect: false,
                    enableSuggestions: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    decoration: InputDecoration(
                      labelText: localizations.translate('password'),
                      prefixIcon: const Icon(Icons.lock_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: Validators.validatePassword,
                  ),
                  const SizedBox(height: AppDimensions.lg),

                  // Confirm Password Field (Register Mode only) with Visibility Toggle
                  if (_isRegisterMode) ...[
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      ],
                      decoration: InputDecoration(
                        labelText: isAr ? 'تأكيد كلمة المرور' : 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword = !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return isAr ? 'تأكيد كلمة المرور مطلوب' : 'Confirm Password is required';
                        }
                        if (val != _passwordController.text) {
                          return isAr ? 'كلمات المرور غير متطابقة' : 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppDimensions.xxl),
                  ] else ...[
                    const SizedBox(height: AppDimensions.xl),
                  ],

                  // Submit Button
                  ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : (_isRegisterMode ? _handleRegister : _handleLogin),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: AppDimensions.lg),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isRegisterMode
                                ? (isAr ? 'إنشاء حساب' : 'Create Account')
                                : localizations.translate('login'),
                          ),
                  ),

                  // Biometric Auth Button (If available and in Login mode)
                  if (!_isRegisterMode && _canCheckBiometrics) ...[
                    const SizedBox(height: AppDimensions.md),
                    OutlinedButton.icon(
                      onPressed: _handleBiometricAuth,
                      icon: const Icon(Icons.fingerprint, size: 28),
                      label: Text(
                        localizations.translate('biometricLogin'),
                      ),
                    ),
                  ],

                  const SizedBox(height: AppDimensions.xl),

                  // Toggle mode text link
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            setState(() {
                              _isRegisterMode = !_isRegisterMode;
                              _errorMessage = null;
                            });
                          },
                    child: Text(
                      _isRegisterMode
                          ? (isAr ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'Already have an account? Login')
                          : (isAr ? 'ليس لديك حساب؟ إنشاء حساب جديد' : "Don't have an account? Register"),
                      style: AppTypography.bodyMedium.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
