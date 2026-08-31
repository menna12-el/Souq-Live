import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/core/errors/app_exception.dart';
import 'package:souq_live_app/data/models/product_model.dart';
import 'package:souq_live_app/data/models/sale_model.dart';
import 'package:souq_live_app/domain/entities/cart.dart';
import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:souq_live_app/domain/repositories/sale_repository.dart';

class SaleRepositoryImpl implements SaleRepository {
  final FirebaseFirestore _firestore;

  SaleRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<Sale> createSale({
    required List<CartItem> items,
    required int discount,
    required String paymentMethod,
    required String cashierId,
  }) async {
    if (items.isEmpty) {
      throw const ValidationException(
        field: 'cart',
        validationMessage: 'Cart is empty. Cannot perform checkout.',
      );
    }

    final saleRef = _firestore.collection('sales').doc();
    late Sale completedSale;

    await _firestore.runTransaction((transaction) async {
      // 1. Fetch current details of all products to verify stock & snapshot cost
      final List<Map<String, dynamic>> productRefsAndQuantities = [];
      final Map<String, DocumentSnapshot> productSnapshots = {};

      for (final cartItem in items) {
        final ref = _firestore.collection('products').doc(cartItem.product.id);
        productRefsAndQuantities.add({
          'ref': ref,
          'qty': cartItem.quantity,
          'productId': cartItem.product.id,
        });
      }

      // Read all products in the transaction (all reads must come before any writes)
      for (final item in productRefsAndQuantities) {
        final ref = item['ref'] as DocumentReference;
        final snapshot = await transaction.get(ref);
        productSnapshots[item['productId'] as String] = snapshot;
      }

      final List<SaleItem> saleItems = [];
      int calculatedSubtotal = 0;
      int calculatedTotalCost = 0;

      // 2. Validate stock
      for (final cartItem in items) {
        final snapshot = productSnapshots[cartItem.product.id];
        if (snapshot == null || !snapshot.exists) {
          throw NotFoundException(entity: 'Product', entityId: cartItem.product.id);
        }

        final dbProduct = ProductModel.fromFirestore(snapshot);
        if (!dbProduct.isActive) {
          throw ValidationException(
            field: 'product',
            validationMessage: 'Product ${dbProduct.nameAr} is currently inactive and cannot be sold.',
          );
        }

        if (dbProduct.stock < cartItem.quantity) {
          // Insufficient stock found - transaction will abort and preserve cart
          throw InsufficientStockException(
            productId: dbProduct.id,
            productName: dbProduct.nameAr,
            requested: cartItem.quantity,
            available: dbProduct.stock,
          );
        }

        // 3. Subtract stock and calculate snapshot pricing
        final finalStock = dbProduct.stock - cartItem.quantity;
        transaction.update(snapshot.reference, {
          'stock': finalStock,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final saleItem = SaleItem(
          productId: dbProduct.id,
          nameSnapshot: dbProduct.nameAr,
          qty: cartItem.quantity,
          unitPrice: dbProduct.sellPrice, // snapshotted sell price
          unitCost: dbProduct.avgCost,   // snapshotted weighted avg cost
        );
        saleItems.add(saleItem);

        calculatedSubtotal += saleItem.lineTotal;
        calculatedTotalCost += saleItem.lineCost;
      }

      final finalTotal = (calculatedSubtotal - discount).clamp(0, calculatedSubtotal);
      final finalProfit = finalTotal - calculatedTotalCost;

      final sale = Sale(
        id: saleRef.id,
        items: saleItems,
        total: finalTotal,
        totalCost: calculatedTotalCost,
        profit: finalProfit,
        discount: discount,
        paymentMethod: paymentMethod,
        cashierId: cashierId,
        createdAt: DateTime.now(),
      );

      // 4. Create Sale document
      transaction.set(saleRef, SaleModel.toFirestore(sale));
      completedSale = sale;
    });

    return completedSale;
  }

  @override
  Stream<List<Sale>> watchTodaySales({String? cashierId}) {
    final now = DateTime.now();
    final startOfToday = Timestamp.fromDate(DateTime(now.year, now.month, now.day));
    final endOfToday = Timestamp.fromDate(DateTime(now.year, now.month, now.day, 23, 59, 59));

    Query query = _firestore
        .collection('sales')
        .where('createdAt', isGreaterThanOrEqualTo: startOfToday)
        .where('createdAt', isLessThanOrEqualTo: endOfToday);

    if (cashierId != null) {
      query = query.where('cashierId', isEqualTo: cashierId);
    }

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => SaleModel.fromFirestore(doc))
        .toList());
  }

  @override
  Future<List<Sale>> getSalesByDateRange(DateTime start, DateTime end) async {
    final startTimestamp = Timestamp.fromDate(start);
    final endTimestamp = Timestamp.fromDate(end);

    final snapshot = await _firestore
        .collection('sales')
        .where('createdAt', isGreaterThanOrEqualTo: startTimestamp)
        .where('createdAt', isLessThanOrEqualTo: endTimestamp)
        .get();

    return snapshot.docs.map((doc) => SaleModel.fromFirestore(doc)).toList();
  }

  @override
  Stream<List<Sale>> watchCashierSales(String cashierId, DateTime date) {
    final startOfDate = Timestamp.fromDate(DateTime(date.year, date.month, date.day));
    final endOfDate = Timestamp.fromDate(DateTime(date.year, date.month, date.day, 23, 59, 59));

    return _firestore
        .collection('sales')
        .where('cashierId', isEqualTo: cashierId)
        .where('createdAt', isGreaterThanOrEqualTo: startOfDate)
        .where('createdAt', isLessThanOrEqualTo: endOfDate)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SaleModel.fromFirestore(doc))
            .toList());
  }
}
