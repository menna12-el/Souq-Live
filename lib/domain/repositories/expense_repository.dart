import 'package:souq_live_app/domain/entities/expense.dart';

abstract class ExpenseRepository {
  Future<void> createExpense(Expense expense);
  Stream<List<Expense>> watchExpenses({DateTime? start, DateTime? end});
  Future<List<Expense>> getExpensesByDateRange(DateTime start, DateTime end);
}
