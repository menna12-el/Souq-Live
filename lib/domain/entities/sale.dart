import 'package:equatable/equatable.dart';

/// Individual item within a sale — preserves historical pricing snapshot.
///
/// Historical snapshots ensure profit reports remain correct even
/// after product prices change.
class SaleItem extends Equatable {
  final String productId;
  final String nameSnapshot;
  final int qty;
  final int unitPrice; // piastres — sell price at time of sale
  final int unitCost;  // piastres — avg cost at time of sale

  const SaleItem({
    required this.productId,
    required this.nameSnapshot,
    required this.qty,
    required this.unitPrice,
    required this.unitCost,
  });

  int get lineTotal => unitPrice * qty;
  int get lineCost => unitCost * qty;
  int get lineProfit => lineTotal - lineCost;

  SaleItem copyWith({
    String? productId,
    String? nameSnapshot,
    int? qty,
    int? unitPrice,
    int? unitCost,
  }) {
    return SaleItem(
      productId: productId ?? this.productId,
      nameSnapshot: nameSnapshot ?? this.nameSnapshot,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      unitCost: unitCost ?? this.unitCost,
    );
  }

  @override
  List<Object?> get props => [productId, nameSnapshot, qty, unitPrice, unitCost];
}

/// Complete sale record — immutable after creation.
///
/// Sales must NEVER be updated or deleted by clients.
/// All monetary values use historical snapshots.
class Sale extends Equatable {
  final String id;
  final List<SaleItem> items;
  final int total;     // piastres
  final int totalCost; // piastres
  final int profit;    // piastres
  final int discount;  // piastres
  final String paymentMethod; // 'cash' or 'card'
  final String cashierId;
  final DateTime createdAt;

  const Sale({
    required this.id,
    required this.items,
    required this.total,
    required this.totalCost,
    required this.profit,
    required this.discount,
    required this.paymentMethod,
    required this.cashierId,
    required this.createdAt,
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.qty);

  Sale copyWith({
    String? id,
    List<SaleItem>? items,
    int? total,
    int? totalCost,
    int? profit,
    int? discount,
    String? paymentMethod,
    String? cashierId,
    DateTime? createdAt,
  }) {
    return Sale(
      id: id ?? this.id,
      items: items ?? this.items,
      total: total ?? this.total,
      totalCost: totalCost ?? this.totalCost,
      profit: profit ?? this.profit,
      discount: discount ?? this.discount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashierId: cashierId ?? this.cashierId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id, items, total, totalCost, profit,
        discount, paymentMethod, cashierId, createdAt,
      ];
}
