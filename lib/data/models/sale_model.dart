import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/domain/entities/sale.dart';

class SaleModel {
  static Sale fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final itemsList = (data['items'] as List<dynamic>? ?? []).map((itemData) {
      final map = itemData as Map<String, dynamic>;
      return SaleItem(
        productId: map['productId'] as String? ?? '',
        nameSnapshot: map['nameSnapshot'] as String? ?? '',
        qty: (map['qty'] as num? ?? 0).toInt(),
        unitPrice: (map['unitPrice'] as num? ?? 0).toInt(),
        unitCost: (map['unitCost'] as num? ?? 0).toInt(),
      );
    }).toList();

    return Sale(
      id: doc.id,
      items: itemsList,
      total: (data['total'] as num? ?? 0).toInt(),
      totalCost: (data['totalCost'] as num? ?? 0).toInt(),
      profit: (data['profit'] as num? ?? 0).toInt(),
      discount: (data['discount'] as num? ?? 0).toInt(),
      paymentMethod: data['paymentMethod'] as String? ?? 'cash',
      cashierId: data['cashierId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static Map<String, dynamic> toFirestore(Sale sale) {
    return {
      'items': sale.items.map((item) => {
        'productId': item.productId,
        'nameSnapshot': item.nameSnapshot,
        'qty': item.qty,
        'unitPrice': item.unitPrice,
        'unitCost': item.unitCost,
      }).toList(),
      'total': sale.total,
      'totalCost': sale.totalCost,
      'profit': sale.profit,
      'discount': sale.discount,
      'paymentMethod': sale.paymentMethod,
      'cashierId': sale.cashierId,
      'createdAt': Timestamp.fromDate(sale.createdAt),
    };
  }
}
