import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/domain/entities/stock_entry.dart';

class StockEntryModel {
  static StockEntry fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StockEntry(
      id: doc.id,
      productId: data['productId'] as String? ?? '',
      barcode: data['barcode'] as String? ?? '',
      quantity: (data['quantity'] as num? ?? 0).toInt(),
      unitCost: (data['unitCost'] as num? ?? 0).toInt(),
      supplier: data['supplier'] as String? ?? '',
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static Map<String, dynamic> toFirestore(StockEntry entry) {
    return {
      'productId': entry.productId,
      'barcode': entry.barcode,
      'quantity': entry.quantity,
      'unitCost': entry.unitCost,
      'supplier': entry.supplier,
      'expiresAt': entry.expiresAt != null ? Timestamp.fromDate(entry.expiresAt!) : null,
      'createdBy': entry.createdBy,
      'createdAt': Timestamp.fromDate(entry.createdAt),
    };
  }
}
