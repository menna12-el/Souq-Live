import 'package:equatable/equatable.dart';

/// Stock entry — records each inventory receiving event.
class StockEntry extends Equatable {
  final String id;
  final String productId;
  final String barcode;
  final int quantity;
  final int unitCost; // piastres
  final String supplier;
  final DateTime? expiresAt;
  final String createdBy;
  final DateTime createdAt;

  const StockEntry({
    required this.id,
    required this.productId,
    required this.barcode,
    required this.quantity,
    required this.unitCost,
    required this.supplier,
    this.expiresAt,
    required this.createdBy,
    required this.createdAt,
  });

  int get totalCost => quantity * unitCost;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  bool get isExpiringSoon =>
      expiresAt != null &&
      expiresAt!.isBefore(DateTime.now().add(const Duration(days: 7))) &&
      !isExpired;

  StockEntry copyWith({
    String? id,
    String? productId,
    String? barcode,
    int? quantity,
    int? unitCost,
    String? supplier,
    DateTime? expiresAt,
    String? createdBy,
    DateTime? createdAt,
  }) {
    return StockEntry(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      barcode: barcode ?? this.barcode,
      quantity: quantity ?? this.quantity,
      unitCost: unitCost ?? this.unitCost,
      supplier: supplier ?? this.supplier,
      expiresAt: expiresAt ?? this.expiresAt,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id, productId, barcode, quantity, unitCost,
        supplier, expiresAt, createdBy, createdAt,
      ];
}
