import 'package:equatable/equatable.dart';

/// Product entity — core inventory item.
///
/// All monetary values are in **piastres** (integer).
class Product extends Equatable {
  final String id;
  final String barcode;
  final String nameAr;
  final String category;
  final int sellPrice;
  final int avgCost;
  final int stock;
  final int minStock;
  final bool isActive;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.barcode,
    required this.nameAr,
    required this.category,
    required this.sellPrice,
    required this.avgCost,
    required this.stock,
    required this.minStock,
    required this.isActive,
    required this.updatedAt,
  });

  bool get isLowStock => stock <= minStock;
  int get stockValue => stock * avgCost;

  Product copyWith({
    String? id,
    String? barcode,
    String? nameAr,
    String? category,
    int? sellPrice,
    int? avgCost,
    int? stock,
    int? minStock,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      nameAr: nameAr ?? this.nameAr,
      category: category ?? this.category,
      sellPrice: sellPrice ?? this.sellPrice,
      avgCost: avgCost ?? this.avgCost,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id, barcode, nameAr, category, sellPrice,
        avgCost, stock, minStock, isActive, updatedAt,
      ];
}
