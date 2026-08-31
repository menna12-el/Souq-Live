import 'package:equatable/equatable.dart';

/// Pre-aggregated daily summary for efficient reporting.
///
/// Generated/updated by Cloud Functions when sales/expenses are created.
/// Owner reads ~30 summaries for monthly report instead of thousands of sales.
class DailySummary extends Equatable {
  final String id; // yyyy-MM-dd
  final int salesCount;
  final int revenue;  // piastres
  final int cost;     // piastres
  final int profit;   // piastres
  final int expenses; // piastres
  final Map<String, int> topProducts; // productId -> quantity sold
  final DateTime date;

  const DailySummary({
    required this.id,
    required this.salesCount,
    required this.revenue,
    required this.cost,
    required this.profit,
    required this.expenses,
    required this.topProducts,
    required this.date,
  });

  int get net => profit - expenses;

  DailySummary copyWith({
    String? id,
    int? salesCount,
    int? revenue,
    int? cost,
    int? profit,
    int? expenses,
    Map<String, int>? topProducts,
    DateTime? date,
  }) {
    return DailySummary(
      id: id ?? this.id,
      salesCount: salesCount ?? this.salesCount,
      revenue: revenue ?? this.revenue,
      cost: cost ?? this.cost,
      profit: profit ?? this.profit,
      expenses: expenses ?? this.expenses,
      topProducts: topProducts ?? this.topProducts,
      date: date ?? this.date,
    );
  }

  @override
  List<Object?> get props => [
        id, salesCount, revenue, cost, profit,
        expenses, topProducts, date,
      ];
}
