import 'package:equatable/equatable.dart';

/// Represents an expense/income category
class Category extends Equatable {
  final String id;
  final String name;
  final String icon; // emoji or icon name
  final int color; // ARGB color value
  final bool isCustom; // user-defined vs predefined
  final String? userId; // null for predefined categories

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.isCustom = false,
    this.userId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'isCustom': isCustom ? 1 : 0,
        'userId': userId,
      };

  factory Category.fromMap(Map<String, dynamic> map) => Category(
        id: map['id'] as String,
        name: map['name'] as String,
        icon: map['icon'] as String,
        color: map['color'] as int,
        isCustom: (map['isCustom'] as int?) == 1,
        userId: map['userId'] as String?,
      );

  Category copyWith({
    String? id,
    String? name,
    String? icon,
    int? color,
    bool? isCustom,
    String? userId,
  }) =>
      Category(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        isCustom: isCustom ?? this.isCustom,
        userId: userId ?? this.userId,
      );

  @override
  List<Object?> get props => [id, name, icon, color, isCustom, userId];
}

/// Predefined default categories
class DefaultCategories {
  static const List<Category> all = [
    Category(
      id: 'cat_food',
      name: 'Food & Dining',
      icon: '🍔',
      color: 0xFF6366F1,
    ),
    Category(
      id: 'cat_travel',
      name: 'Travel',
      icon: '✈️',
      color: 0xFF10B981,
    ),
    Category(
      id: 'cat_bills',
      name: 'Bills & Utilities',
      icon: '🧾',
      color: 0xFFF59E0B,
    ),
    Category(
      id: 'cat_shopping',
      name: 'Shopping',
      icon: '🛍️',
      color: 0xFFEC4899,
    ),
    Category(
      id: 'cat_health',
      name: 'Health & Fitness',
      icon: '💊',
      color: 0xFF8B5CF6,
    ),
    Category(
      id: 'cat_entertainment',
      name: 'Entertainment',
      icon: '🎮',
      color: 0xFF14B8A6,
    ),
    Category(
      id: 'cat_education',
      name: 'Education',
      icon: '📚',
      color: 0xFF3B82F6,
    ),
    Category(
      id: 'cat_salary',
      name: 'Salary',
      icon: '💼',
      color: 0xFF10B981,
    ),
    Category(
      id: 'cat_freelance',
      name: 'Freelance',
      icon: '💻',
      color: 0xFF6366F1,
    ),
    Category(
      id: 'cat_investment',
      name: 'Investment',
      icon: '📈',
      color: 0xFFF59E0B,
    ),
    Category(
      id: 'cat_other',
      name: 'Other',
      icon: '📦',
      color: 0xFFF97316,
    ),
  ];
}
