import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/domain/entities/product.dart';

class ProductModel {
  static Product fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      barcode: data['barcode'] as String? ?? '',
      nameAr: data['nameAr'] as String? ?? '',
      category: data['category'] as String? ?? '',
      sellPrice: (data['sellPrice'] as num? ?? 0).toInt(),
      avgCost: (data['avgCost'] as num? ?? 0).toInt(),
      stock: (data['stock'] as num? ?? 0).toInt(),
      minStock: (data['minStock'] as num? ?? 0).toInt(),
      isActive: data['isActive'] as bool? ?? true,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static Map<String, dynamic> toFirestore(Product product) {
    return {
      'barcode': product.barcode,
      'nameAr': product.nameAr,
      'category': product.category,
      'sellPrice': product.sellPrice,
      'avgCost': product.avgCost,
      'stock': product.stock,
      'minStock': product.minStock,
      'isActive': product.isActive,
      'updatedAt': Timestamp.fromDate(product.updatedAt),
    };
  }
}
