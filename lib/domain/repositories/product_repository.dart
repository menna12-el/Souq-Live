import 'package:souq_live_app/domain/entities/product.dart';

/// Abstract product repository — defines operations without Firestore coupling.
abstract class ProductRepository {
  /// Watches all active products in realtime.
  Stream<List<Product>> watchProducts();

  /// Watches a single product in realtime.
  Stream<Product?> watchProduct(String productId);

  /// Gets a product by its barcode (returns null if not found).
  Future<Product?> getProductByBarcode(String barcode);

  /// Gets a product by its document ID.
  Future<Product?> getProductById(String productId);

  /// Searches products by name.
  Future<List<Product>> searchProducts(String query);

  /// Gets all products with stock <= minStock.
  Future<List<Product>> getLowStockProducts();

  /// Watches low-stock products in realtime.
  Stream<List<Product>> watchLowStockProducts();

  /// Creates a new product. Returns the generated document ID.
  Future<String> createProduct(Product product);

  /// Updates product fields.
  Future<void> updateProduct(Product product);

  /// Atomically receives stock: updates product stock, avgCost, and creates stock entry.
  Future<void> receiveStock({
    required String productId,
    required int quantity,
    required int unitCost,
    required String supplier,
    DateTime? expiresAt,
    required String userId,
  });

  /// Records a stock take discrepancy and adjusts stock.
  Future<void> recordStockTake({
    required String productId,
    required int countedStock,
    required String userId,
  });
}
