import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/constants/app_config.dart';
import 'package:souq_live_app/core/di/service_locator.dart';
import 'package:souq_live_app/core/localization/app_localizations.dart';
import 'package:souq_live_app/core/providers/app_settings_provider.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/core/services/connectivity_service.dart';
import 'package:souq_live_app/core/services/biometric_service.dart';
import 'package:souq_live_app/core/services/deep_link_service.dart';
import 'package:souq_live_app/core/theme/app_theme.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';
import 'package:souq_live_app/domain/repositories/expense_repository.dart';
import 'package:souq_live_app/domain/repositories/summary_repository.dart';
import 'package:souq_live_app/domain/repositories/user_repository.dart';
import 'package:souq_live_app/domain/repositories/stock_entry_repository.dart';
import 'package:souq_live_app/features/auth/auth_wrapper.dart';

class SouqLiveApp extends StatelessWidget {
  const SouqLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppSettingsProvider>(create: (_) => AppSettingsProvider()),
        Provider<AuthService>.value(value: getIt<AuthService>()),
        Provider<ConnectivityService>.value(value: getIt<ConnectivityService>()),
        Provider<BiometricService>.value(value: getIt<BiometricService>()),
        Provider<DeepLinkService>.value(value: getIt<DeepLinkService>()),
        Provider<ProductRepository>.value(value: getIt<ProductRepository>()),
        Provider<SaleRepository>.value(value: getIt<SaleRepository>()),
        Provider<ExpenseRepository>.value(value: getIt<ExpenseRepository>()),
        Provider<SummaryRepository>.value(value: getIt<SummaryRepository>()),
        Provider<UserRepository>.value(value: getIt<UserRepository>()),
        Provider<StockEntryRepository>.value(value: getIt<StockEntryRepository>()),
      ],
      child: const _MaterialApp(),
    );
  }
}

class _MaterialApp extends StatelessWidget {
  const _MaterialApp();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(AppConfig.flavor),
      darkTheme: AppTheme.darkTheme(AppConfig.flavor),
      themeMode: settings.themeMode,
      locale: settings.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('ar', ''),
      ],
      home: const AuthWrapper(),
    );
  }
}
