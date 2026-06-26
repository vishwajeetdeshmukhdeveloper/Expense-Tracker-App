import 'package:equatable/equatable.dart';

/// Represents a monthly budget for a category or overall
class Budget extends Equatable {
  final String id;
  final String userId;
  final String? categoryId; // null = overall budget
  final String? categoryName;
  final double limit;
  final double spent;
  final int month; // 1-12
  final int year;
  final DateTime createdAt;

  const Budget({
    required this.id,
    required this.userId,
    this.categoryId,
    this.categoryName,
    required this.limit,
    this.spent = 0.0,
    required this.month,
    required this.year,
    required this.createdAt,
  });

  /// Percentage of budget used (0.0 - 1.0+)
  double get usagePercentage => limit > 0 ? (spent / limit).clamp(0.0, 2.0) : 0.0;

  /// Remaining budget amount
  double get remaining => limit - spent;

  /// Whether budget has been exceeded
  bool get isExceeded => spent > limit;

  /// Whether budget is nearing limit (>80%)
  bool get isNearingLimit => usagePercentage >= 0.8 && !isExceeded;

  bool get isOverall => categoryId == null;

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'limit': limit,
        'spent': spent,
        'month': month,
        'year': year,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Budget.fromMap(Map<String, dynamic> map) => Budget(
        id: map['id'] as String,
        userId: map['userId'] as String,
        categoryId: map['categoryId'] as String?,
        categoryName: map['categoryName'] as String?,
        limit: (map['limit'] as num).toDouble(),
        spent: (map['spent'] as num).toDouble(),
        month: map['month'] as int,
        year: map['year'] as int,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  Budget copyWith({
    String? id,
    String? userId,
    String? categoryId,
    String? categoryName,
    double? limit,
    double? spent,
    int? month,
    int? year,
    DateTime? createdAt,
  }) =>
      Budget(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        categoryId: categoryId ?? this.categoryId,
        categoryName: categoryName ?? this.categoryName,
        limit: limit ?? this.limit,
        spent: spent ?? this.spent,
        month: month ?? this.month,
        year: year ?? this.year,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  List<Object?> get props => [id, userId, categoryId, limit, spent, month, year];
}
