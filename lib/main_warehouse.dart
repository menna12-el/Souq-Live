import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:souq_live_app/core/constants/app_config.dart';
import 'package:souq_live_app/core/di/service_locator.dart';
import 'package:souq_live_app/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppConfig.flavor = AppFlavor.warehouse;

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  await setupServiceLocator();

  runApp(const SouqLiveApp());
}