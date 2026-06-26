import 'package:equatable/equatable.dart';

/// Enum for transaction type
enum TransactionType { income, expense }

/// Enum for recurring frequency
enum RecurringFrequency { none, daily, weekly, monthly }

/// Core Transaction model representing income or expense
class Transaction extends Equatable {
  final String id;
  final String userId;
  final double amount;
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final int categoryColor;
  final TransactionType type;
  final DateTime date;
  final String? note;
  final RecurringFrequency recurringFrequency;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Transaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.type,
    required this.date,
    this.note,
    this.recurringFrequency = RecurringFrequency.none,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isExpense => type == TransactionType.expense;
  bool get isIncome => type == TransactionType.income;
  bool get isRecurring => recurringFrequency != RecurringFrequency.none;

  /// Convert to Firestore/SQLite map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'categoryIcon': categoryIcon,
      'categoryColor': categoryColor,
      'type': type.name,
      'date': date.toIso8601String(),
      'note': note,
      'recurringFrequency': recurringFrequency.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create Transaction from Firestore/SQLite map
  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as String,
      userId: map['userId'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['categoryId'] as String,
      categoryName: map['categoryName'] as String,
      categoryIcon: map['categoryIcon'] as String? ?? '💰',
      categoryColor: map['categoryColor'] as int? ?? 0xFF6366F1,
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TransactionType.expense,
      ),
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
      recurringFrequency: RecurringFrequency.values.firstWhere(
        (e) => e.name == map['recurringFrequency'],
        orElse: () => RecurringFrequency.none,
      ),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  /// CopyWith for immutable updates
  Transaction copyWith({
    String? id,
    String? userId,
    double? amount,
    String? categoryId,
    String? categoryName,
    String? categoryIcon,
    int? categoryColor,
    TransactionType? type,
    DateTime? date,
    String? note,
    RecurringFrequency? recurringFrequency,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      categoryColor: categoryColor ?? this.categoryColor,
      type: type ?? this.type,
      date: date ?? this.date,
      note: note ?? this.note,
      recurringFrequency: recurringFrequency ?? this.recurringFrequency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        amount,
        categoryId,
        type,
        date,
        note,
        recurringFrequency,
      ];
}
