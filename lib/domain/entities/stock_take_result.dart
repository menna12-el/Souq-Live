import 'package:equatable/equatable.dart';

/// Stock take discrepancy record.
///
/// Records the difference between system stock and physically counted stock.
/// Never silently overwrites expected stock without recording the discrepancy.
class StockTakeResult extends Equatable {
  final String id;
  final String productId;
  final String productName;
  final int expectedStock;
  final int countedStock;
  final int discrepancy; // countedStock - expectedStock
  final DateTime timestamp;
  final String performedBy;

  const StockTakeResult({
    required this.id,
    required this.productId,
    required this.productName,
    required this.expectedStock,
    required this.countedStock,
    required this.discrepancy,
    required this.timestamp,
    required this.performedBy,
  });

  bool get hasDiscrepancy => discrepancy != 0;
  bool get isOverage => discrepancy > 0;
  bool get isShortage => discrepancy < 0;

  StockTakeResult copyWith({
    String? id,
    String? productId,
    String? productName,
    int? expectedStock,
    int? countedStock,
    int? discrepancy,
    DateTime? timestamp,
    String? performedBy,
  }) {
    return StockTakeResult(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      expectedStock: expectedStock ?? this.expectedStock,
      countedStock: countedStock ?? this.countedStock,
      discrepancy: discrepancy ?? this.discrepancy,
      timestamp: timestamp ?? this.timestamp,
      performedBy: performedBy ?? this.performedBy,
    );
  }

  @override
  List<Object?> get props => [
        id, productId, productName, expectedStock,
        countedStock, discrepancy, timestamp, performedBy,
      ];
}
