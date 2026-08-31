import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/core/services/connectivity_service.dart';
import 'package:souq_live_app/core/services/biometric_service.dart';
import 'package:souq_live_app/core/services/deep_link_service.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';
import 'package:souq_live_app/domain/repositories/expense_repository.dart';
import 'package:souq_live_app/domain/repositories/summary_repository.dart';
import 'package:souq_live_app/domain/repositories/user_repository.dart';
import 'package:souq_live_app/domain/repositories/stock_entry_repository.dart';
import 'package:souq_live_app/data/repositories/product_repository_impl.dart';
import 'package:souq_live_app/data/repositories/sale_repository_impl.dart';
import 'package:souq_live_app/data/repositories/expense_repository_impl.dart';
import 'package:souq_live_app/data/repositories/summary_repository_impl.dart';
import 'package:souq_live_app/data/repositories/user_repository_impl.dart';
import 'package:souq_live_app/data/repositories/stock_entry_repository_impl.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator({
  FirebaseFirestore? firestore,
  FirebaseAuth? firebaseAuth,
}) async {
  // Firebase
  final fs = firestore ?? FirebaseFirestore.instance;
  final auth = firebaseAuth ?? FirebaseAuth.instance;
  getIt.registerSingleton<FirebaseFirestore>(fs);
  getIt.registerSingleton<FirebaseAuth>(auth);

  // Services
  getIt.registerLazySingleton<ConnectivityService>(() => ConnectivityService());
  getIt.registerLazySingleton<BiometricService>(() => BiometricService());
  getIt.registerLazySingleton<DeepLinkService>(() => DeepLinkService()..init());
  getIt.registerLazySingleton<AuthService>(() => AuthService(
        firebaseAuth: getIt<FirebaseAuth>(),
        firestore: getIt<FirebaseFirestore>(),
      ));

  // Repositories
  getIt.registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(firestore: getIt<FirebaseFirestore>()));
  getIt.registerLazySingleton<SaleRepository>(
      () => SaleRepositoryImpl(firestore: getIt<FirebaseFirestore>()));
  getIt.registerLazySingleton<ExpenseRepository>(
      () => ExpenseRepositoryImpl(firestore: getIt<FirebaseFirestore>()));
  getIt.registerLazySingleton<SummaryRepository>(
      () => SummaryRepositoryImpl(firestore: getIt<FirebaseFirestore>()));
  getIt.registerLazySingleton<UserRepository>(
      () => UserRepositoryImpl(firestore: getIt<FirebaseFirestore>()));
  getIt.registerLazySingleton<StockEntryRepository>(
      () => StockEntryRepositoryImpl(firestore: getIt<FirebaseFirestore>()));
}
