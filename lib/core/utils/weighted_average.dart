/// Weighted Average Cost Calculator
///
/// Pure, testable business function for inventory costing.
/// All values in **piastres** (integers).
class WeightedAverage {
  WeightedAverage._();

  /// Calculates the new weighted-average cost after receiving stock.
  ///
  /// Formula:
  /// ```
  /// newAvgCost = (existingStock * existingAvgCost + receivedQty * receivedUnitCost)
  ///              / (existingStock + receivedQty)
  /// ```
  ///
  /// Returns [receivedUnitCost] if there is no existing stock (first receipt).
  /// Returns [existingAvgCost] if [receivedQty] is zero.
  /// Throws [ArgumentError] if [receivedQty] is negative.
  ///
  /// Rounding: uses integer division with rounding-half-up.
  static int calculateWeightedAverageCost({
    required int existingStock,
    required int existingAvgCost,
    required int receivedQty,
    required int receivedUnitCost,
  }) {
    if (receivedQty < 0) {
      throw ArgumentError('receivedQty must be non-negative, got $receivedQty');
    }
    if (receivedQty == 0) {
      return existingAvgCost;
    }
    if (existingStock <= 0) {
      // First receipt or zero stock: new cost is the received unit cost
      return receivedUnitCost;
    }

    final totalStock = existingStock + receivedQty;
    final totalValue =
        existingStock * existingAvgCost + receivedQty * receivedUnitCost;

    // Integer division with rounding half-up
    return (totalValue + totalStock ~/ 2) ~/ totalStock;
  }
}
