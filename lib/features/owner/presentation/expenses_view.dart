import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/theme/app_typography.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/validators.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/domain/entities/expense.dart';
import 'package:souq_live_app/domain/repositories/expense_repository.dart';

class ExpensesView extends StatefulWidget {
  const ExpensesView({super.key});

  @override
  State<ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends State<ExpensesView> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _category = 'utilities';
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final expenseRepo = context.read<ExpenseRepository>();
      final amountPiastres = Money.toPiastres(_amountController.text);

      final expense = Expense(
        id: '',
        amount: amountPiastres,
        category: _category,
        note: _noteController.text.trim(),
        createdAt: DateTime.now(),
      );

      await expenseRepo.createExpense(expense);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense recorded successfully!'),
          backgroundColor: AppColors.success,
        ),
      );

      setState(() {
        _amountController.clear();
        _noteController.clear();
        _category = 'utilities';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to save expense: $e';
      });
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseRepo = context.read<ExpenseRepository>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.md),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr ? 'تسجيل مصروف جديد' : 'Record New Expense',
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(height: AppDimensions.md),
                    if (_errorMessage != null) ...[
                      Text(_errorMessage!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: AppDimensions.sm),
                    ],
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: isAr ? 'قيمة المصروف (ج.م)' : 'Expense Amount (EGP)',
                        prefixIcon: const Icon(Icons.attach_money),
                        hintText: 'e.g. 500.00',
                      ),
                      validator: Validators.validatePrice,
                    ),
                    const SizedBox(height: AppDimensions.md),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الفئة' : 'Category',
                        prefixIcon: const Icon(Icons.category_outlined),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'rent',
                          child: Text(isAr ? 'إيجار' : 'Rent'),
                        ),
                        DropdownMenuItem(
                          value: 'utilities',
                          child: Text(isAr ? 'مرافق وخدمات' : 'Utilities'),
                        ),
                        DropdownMenuItem(
                          value: 'salaries',
                          child: Text(isAr ? 'مرتبات' : 'Salaries'),
                        ),
                        DropdownMenuItem(
                          value: 'other',
                          child: Text(isAr ? 'أخرى' : 'Other'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _category = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: AppDimensions.md),
                    TextFormField(
                      controller: _noteController,
                      decoration: InputDecoration(
                        labelText: isAr ? 'ملاحظات / البيان' : 'Notes / Description',
                        prefixIcon: const Icon(Icons.description_outlined),
                      ),
                      validator: (val) => Validators.validateRequired(
                        val,
                        isAr ? 'البيان' : 'Notes',
                      ),
                    ),
                    const SizedBox(height: AppDimensions.lg),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _handleSaveExpense,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(isAr ? 'حفظ المصروف' : 'Save Expense'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          Text(
            isAr ? 'سجل المصروفات الأخير' : 'Recent Expenses Log',
            style: AppTypography.headlineSmall,
          ),
          const SizedBox(height: AppDimensions.sm),
          StreamBuilder<List<Expense>>(
            stream: expenseRepo.watchExpenses(start: AppDateUtils.thisMonth().start, end: AppDateUtils.thisMonth().end),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final expenses = snapshot.data ?? [];

              if (expenses.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.xl),
                    child: Center(
                      child: Text(
                        isAr ? 'لم يتم تسجيل مصروفات اليوم.' : 'No expenses recorded today.',
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: expenses.length,
                itemBuilder: (context, index) {
                  final expense = expenses[index];
                  return Card(
                    child: ListTile(
                      title: Text(expense.note, style: AppTypography.titleMedium),
                      subtitle: Text(
                        isAr
                            ? 'الفئة: ${expense.category.toUpperCase()} | ${AppDateUtils.formatDate(expense.createdAt)}'
                            : 'Category: ${expense.category.toUpperCase()} | ${AppDateUtils.formatDate(expense.createdAt)}',
                      ),
                      trailing: Text(
                        Money.formatEGP(expense.amount, locale: lang),
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
