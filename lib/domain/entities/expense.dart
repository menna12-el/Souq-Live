import 'package:equatable/equatable.dart';

/// Business expense record.
class Expense extends Equatable {
  final String id;
  final int amount; // piastres
  final String category; // rent, salaries, utilities, purchases, other
  final String note;
  final DateTime createdAt;

  const Expense({
    required this.id,
    required this.amount,
    required this.category,
    required this.note,
    required this.createdAt,
  });

  static const List<String> categories = [
    'rent',
    'salaries',
    'utilities',
    'purchases',
    'other',
  ];

  Expense copyWith({
    String? id,
    int? amount,
    String? category,
    String? note,
    DateTime? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, amount, category, note, createdAt];
}
