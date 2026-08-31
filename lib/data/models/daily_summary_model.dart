import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/domain/entities/daily_summary.dart';

class DailySummaryModel {
  static DailySummary fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final topProdRaw = data['topProducts'] as Map<dynamic, dynamic>? ?? {};
    final Map<String, int> topProdMapped = {};
    topProdRaw.forEach((key, val) {
      topProdMapped[key.toString()] = (val as num? ?? 0).toInt();
    });

    return DailySummary(
      id: doc.id,
      salesCount: (data['salesCount'] as num? ?? 0).toInt(),
      revenue: (data['revenue'] as num? ?? 0).toInt(),
      cost: (data['cost'] as num? ?? 0).toInt(),
      profit: (data['profit'] as num? ?? 0).toInt(),
      expenses: (data['expenses'] as num? ?? 0).toInt(),
      topProducts: topProdMapped,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static Map<String, dynamic> toFirestore(DailySummary summary) {
    return {
      'salesCount': summary.salesCount,
      'revenue': summary.revenue,
      'cost': summary.cost,
      'profit': summary.profit,
      'expenses': summary.expenses,
      'topProducts': summary.topProducts,
      'date': Timestamp.fromDate(summary.date),
    };
  }
}
