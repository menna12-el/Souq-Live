import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/domain/entities/cart.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';
import 'package:souq_live_app/features/cashier/presentation/cashier_dashboard.dart';
import 'package:souq_live_app/features/cashier/state/cart_provider.dart';
import 'package:souq_live_app/core/services/auth_service.dart';
import 'package:souq_live_app/core/services/biometric_service.dart';
import 'package:local_auth/local_auth.dart';
import 'package:souq_live_app/core/constants/app_config.dart';
import 'package:souq_live_app/features/auth/login_screen.dart';
import 'package:souq_live_app/core/localization/app_localizations.dart';
import 'package:souq_live_app/domain/entities/app_user.dart';

// Fake implementations for testing
class FakeProductRepository implements ProductRepository {
  final Map<String, Product> products = {};

  @override
  Future<String> createProduct(Product product) async {
    products[product.id] = product;
    return product.id;
  }

  @override
  Future<Product?> getProductByBarcode(String barcode) async {
    return products.values.firstWhere((p) => p.barcode == barcode);
  }

  @override
  Future<Product?> getProductById(String productId) async => products[productId];

  @override
  Future<List<Product>> getLowStockProducts() async => [];

  @override
  Future<void> receiveStock({
    required String productId,
    required int quantity,
    required int unitCost,
    required String supplier,
    DateTime? expiresAt,
    required String userId,
  }) async {}

  @override
  Future<void> recordStockTake({
    required String productId,
    required int countedStock,
    required String userId,
  }) async {}

  @override
  Future<List<Product>> searchProducts(String query) async => products.values.toList();

  @override
  Future<void> updateProduct(Product product) async {}

  @override
  Stream<Product?> watchProduct(String productId) => Stream.value(products[productId]);

  @override
  Stream<List<Product>> watchProducts() => Stream.value(products.values.toList());

  @override
  Stream<List<Product>> watchLowStockProducts() => Stream.value([]);
}

class FakeSaleRepository implements SaleRepository {
  @override
  Future<Sale> createSale({
    required List<CartItem> items,
    required int discount,
    required String paymentMethod,
    required String cashierId,
  }) async {
    return Sale(
      id: 'test-sale-id',
      items: items.map((item) => SaleItem(
            productId: item.product.id,
            nameSnapshot: item.product.nameAr,
            qty: item.quantity,
            unitPrice: item.product.sellPrice,
            unitCost: item.product.avgCost,
          )).toList(),
      total: items.fold(0, (sum, i) => sum + i.lineTotal) - discount,
      totalCost: 0,
      profit: 0,
      discount: discount,
      paymentMethod: paymentMethod,
      cashierId: cashierId,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<List<Sale>> getSalesByDateRange(DateTime start, DateTime end) async => [];

  @override
  Stream<List<Sale>> watchCashierSales(String cashierId, DateTime date) => Stream.value([]);

  @override
  Stream<List<Sale>> watchTodaySales({String? cashierId}) => Stream.value([]);
}

void main() {
  testWidgets('Scanned product is added to cart correctly', (WidgetTester tester) async {
    final fakeProductRepo = FakeProductRepository();
    final fakeSaleRepo = FakeSaleRepository();

    final testProduct = Product(
      id: '1',
      barcode: '12345',
      nameAr: 'Milk (حليب)',
      category: 'Dairy',
      sellPrice: 2000,
      avgCost: 1500,
      stock: 10,
      minStock: 2,
      isActive: true,
      updatedAt: DateTime.now(),
    );

    await fakeProductRepo.createProduct(testProduct);

    // Build the POS environment
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ProductRepository>.value(value: fakeProductRepo),
          Provider<SaleRepository>.value(value: fakeSaleRepo),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CashierDashboard(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify cashier POS interface is active
    expect(find.byKey(const ValueKey('checkoutButton')), findsOneWidget);

    // Get cart provider and manually add product (simulating scanning)
    final checkoutButtonContext = tester.element(find.byKey(const ValueKey('checkoutButton')));
    final cartProvider = Provider.of<CartProvider>(checkoutButtonContext, listen: false);
    cartProvider.addItem(testProduct);
    await tester.pumpAndSettle();

    // Verify product is listed in the cart
    expect(find.text('Milk (حليب)'), findsOneWidget);
    expect(find.text('20.00 EGP each'), findsOneWidget);
  });

  testWidgets('LoginScreen toggles between Login and Register mode correctly', (WidgetTester tester) async {
    // AppConfig.flavor must be initialized before LoginScreen reads AppConfig.appName
    AppConfig.flavor = AppFlavor.cashier;
    final fakeAuth = FakeAuthService();
    final fakeBio = FakeBiometricService();

    // Set a larger viewport so the toggle button isn't off-screen
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthService>.value(value: fakeAuth),
          Provider<BiometricService>.value(value: fakeBio),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
          ],
          home: Scaffold(
            body: LoginScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify initially in Login mode
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);
    expect(find.text('Confirm Password'), findsNothing);

    // Scroll to and tap Toggle to Register mode
    final registerToggleFinder = find.text("Don't have an account? Register");
    await tester.ensureVisible(registerToggleFinder);
    await tester.tap(registerToggleFinder);
    await tester.pumpAndSettle();

    // Verify fields are visible in Register mode
    expect(find.text('Create New Account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);

    // Scroll to and tap Toggle back to Login mode
    final loginToggleFinder = find.text('Already have an account? Login');
    await tester.ensureVisible(loginToggleFinder);
    await tester.tap(loginToggleFinder);
    await tester.pumpAndSettle();

    // Verify fields are hidden again
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);
    expect(find.text('Confirm Password'), findsNothing);
  });
}

class FakeAuthService implements AuthService {
  @override
  Stream<AppUser?> get authStateChanges => Stream.value(null);

  @override
  Future<AppUser?> get currentUser => Future.value(null);

  @override
  Future<AppUser> signIn(String email, String password, String requiredRole) async {
    return const AppUser(uid: '123', name: 'Test User', role: 'cashier', isActive: true);
  }

  @override
  Future<void> signUp(String email, String password, String name, String role) async {}

  @override
  Future<void> signOut() async {}

  @override
  void dispose() {}
}

class FakeBiometricService implements BiometricService {
  @override
  Future<bool> isDeviceSupported() async => false;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => [];

  @override
  Future<bool> isBiometricEnabled() async => false;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}

  @override
  Future<bool> authenticate({required String localizedReason}) async => false;
}
