// main.dart — Universal entry point that auto-detects flavor.
//
// Works correctly with ALL of:
//   flutter run --flavor warehouse
//   flutter run --flavor cashier
//   flutter run --flavor owner
//   flutter run -t lib/main_warehouse.dart --flavor warehouse
//   flutter run -t lib/main_cashier.dart --flavor cashier
//   flutter run -t lib/main_owner.dart --flavor owner
//
// The flavor is auto-detected from the Flutter appFlavor constant.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:souq_live_app/core/constants/app_config.dart';
import 'package:souq_live_app/core/di/service_locator.dart';
import 'package:souq_live_app/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Auto-detect flavor from Flutter's built-in appFlavor
  // (set by --flavor flag at build/run time)
  final String? flavorString = appFlavor;
  debugPrint('FLAVOR_DEBUG: detected appFlavor = "$flavorString"');

  switch (flavorString) {
    case 'warehouse':
      AppConfig.flavor = AppFlavor.warehouse;
      break;
    case 'owner':
      AppConfig.flavor = AppFlavor.owner;
      break;
    case 'cashier':
    default:
      AppConfig.flavor = AppFlavor.cashier;
      break;
  }

  debugPrint('FLAVOR_DEBUG: AppConfig.flavor = ${AppConfig.flavor}');

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  await setupServiceLocator();

  runApp(const SouqLiveApp());
}
