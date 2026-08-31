import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/domain/entities/expense.dart';

class ExpenseModel {
  static Expense fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Expense(
      id: doc.id,
      amount: (data['amount'] as num? ?? 0).toInt(),
      category: data['category'] as String? ?? 'other',
      note: data['note'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static Map<String, dynamic> toFirestore(Expense expense) {
    return {
      'amount': expense.amount,
      'category': expense.category,
      'note': expense.note,
      'createdAt': Timestamp.fromDate(expense.createdAt),
    };
  }
}
