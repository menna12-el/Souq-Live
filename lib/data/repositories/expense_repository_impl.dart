import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:souq_live_app/data/models/expense_model.dart';
import 'package:souq_live_app/domain/entities/expense.dart';
import 'package:souq_live_app/domain/repositories/expense_repository.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  final FirebaseFirestore _firestore;

  ExpenseRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<void> createExpense(Expense expense) async {
    final docRef = _firestore.collection('expenses').doc();
    final toSave = expense.copyWith(id: docRef.id, createdAt: DateTime.now());
    await docRef.set(ExpenseModel.toFirestore(toSave));
  }

  @override
  Stream<List<Expense>> watchExpenses({DateTime? start, DateTime? end}) {
    Query query = _firestore.collection('expenses');
    if (start != null) {
      query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start));
    }
    if (end != null) {
      query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end));
    }
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => ExpenseModel.fromFirestore(doc))
        .toList());
  }

  @override
  Future<List<Expense>> getExpensesByDateRange(DateTime start, DateTime end) async {
    final snapshot = await _firestore
        .collection('expenses')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();
    return snapshot.docs.map((doc) => ExpenseModel.fromFirestore(doc)).toList();
  }
}
