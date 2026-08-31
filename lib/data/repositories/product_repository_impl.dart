import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';
import 'package:souq_live_app/core/utils/weighted_average.dart';
import 'package:souq_live_app/data/models/product_model.dart';
import 'package:souq_live_app/domain/entities/product.dart';
import 'package:souq_live_app/domain/repositories/product_repository.dart';

class ProductRepositoryImpl implements ProductRepository {
  final FirebaseFirestore _firestore;

  ProductRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<Product>> watchProducts() {
    return _firestore
        .collection('products')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList());
  }

  @override
  Stream<Product?> watchProduct(String productId) {
    return _firestore
        .collection('products')
        .doc(productId)
        .snapshots()
        .map((doc) => doc.exists ? ProductModel.fromFirestore(doc) : null);
  }

  @override
  Future<Product?> getProductByBarcode(String barcode) async {
    final query = await _firestore
        .collection('products')
        .where('barcode', isEqualTo: barcode)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return ProductModel.fromFirestore(query.docs.first);
  }

  @override
  Future<Product?> getProductById(String productId) async {
    final doc = await _firestore.collection('products').doc(productId).get();
    if (!doc.exists) return null;
    return ProductModel.fromFirestore(doc);
  }

  @override
  Future<List<Product>> searchProducts(String query) async {
    final snapshot = await _firestore.collection('products').get();
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      return snapshot.docs
          .map((doc) => ProductModel.fromFirestore(doc))
          .toList();
    }
    return snapshot.docs
        .map((doc) => ProductModel.fromFirestore(doc))
        .where((p) =>
            p.nameAr.toLowerCase().contains(cleanQuery) ||
            p.barcode.contains(cleanQuery) ||
            p.category.toLowerCase().contains(cleanQuery))
        .toList();
  }

  @override
  Future<List<Product>> getLowStockProducts() async {
    final snapshot = await _firestore.collection('products').get();
    return snapshot.docs
        .map((doc) => ProductModel.fromFirestore(doc))
        .where((p) => p.isLowStock)
        .toList();
  }

  @override
  Stream<List<Product>> watchLowStockProducts() {
    return watchProducts().map((list) => list.where((p) => p.isLowStock).toList());
  }

  @override
  Future<String> createProduct(Product product) async {
    // Check if barcode already exists
    final existing = await getProductByBarcode(product.barcode);
    if (existing != null) {
      throw const ValidationException(
        field: 'barcode',
        validationMessage: 'A product with this barcode already exists.',
      );
    }
    final docRef = _firestore.collection('products').doc();
    final toSave = product.copyWith(id: docRef.id, updatedAt: DateTime.now());
    await docRef.set(ProductModel.toFirestore(toSave));
    return docRef.id;
  }

  @override
  Future<void> updateProduct(Product product) async {
    await _firestore
        .collection('products')
        .doc(product.id)
        .set(ProductModel.toFirestore(product.copyWith(updatedAt: DateTime.now())), SetOptions(merge: true));
  }

  @override
  Future<void> receiveStock({
    required String productId,
    required int quantity,
    required int unitCost,
    required String supplier,
    DateTime? expiresAt,
    required String userId,
  }) async {
    if (quantity <= 0) {
      throw const ValidationException(
        field: 'quantity',
        validationMessage: 'Quantity received must be greater than zero.',
      );
    }
    if (unitCost < 0) {
      throw const ValidationException(
        field: 'unitCost',
        validationMessage: 'Unit cost cannot be negative.',
      );
    }

    final productRef = _firestore.collection('products').doc(productId);
    final entryRef = _firestore.collection('stockEntries').doc();

    await _firestore.runTransaction((transaction) async {
      final productSnapshot = await transaction.get(productRef);
      if (!productSnapshot.exists) {
        throw NotFoundException(entity: 'Product', entityId: productId);
      }

      final product = ProductModel.fromFirestore(productSnapshot);
      final currentStock = product.stock;
      final currentAvgCost = product.avgCost;

      // Calculate weighted average cost
      final newAvgCost = WeightedAverage.calculateWeightedAverageCost(
        existingStock: currentStock,
        existingAvgCost: currentAvgCost,
        receivedQty: quantity,
        receivedUnitCost: unitCost,
      );

      final newStock = currentStock + quantity;

      // 1. Create StockEntry
      transaction.set(entryRef, {
        'productId': productId,
        'barcode': product.barcode,
        'quantity': quantity,
        'unitCost': unitCost,
        'supplier': supplier,
        'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
        'createdBy': userId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2. Update Product
      transaction.update(productRef, {
        'stock': newStock,
        'avgCost': newAvgCost,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> recordStockTake({
    required String productId,
    required int countedStock,
    required String userId,
  }) async {
    final productRef = _firestore.collection('products').doc(productId);
    final resultRef = _firestore.collection('stockTakeResults').doc();

    await _firestore.runTransaction((transaction) async {
      final productSnapshot = await transaction.get(productRef);
      if (!productSnapshot.exists) {
        throw NotFoundException(entity: 'Product', entityId: productId);
      }

      final product = ProductModel.fromFirestore(productSnapshot);
      final expectedStock = product.stock;
      final discrepancy = countedStock - expectedStock;

      // 1. Record stock take discrepancy
      transaction.set(resultRef, {
        'productId': productId,
        'productName': product.nameAr,
        'expectedStock': expectedStock,
        'countedStock': countedStock,
        'discrepancy': discrepancy,
        'timestamp': FieldValue.serverTimestamp(),
        'performedBy': userId,
      });

      // 2. Adjust product stock to counted stock
      transaction.update(productRef, {
        'stock': countedStock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
