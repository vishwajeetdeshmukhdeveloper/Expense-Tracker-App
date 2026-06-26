import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/budget.dart';
import '../services/database_service.dart';

/// Manages budget data
class BudgetProvider extends ChangeNotifier {
  String? _userId;
  List<Budget> _budgets = [];
  bool _isLoading = false;

  final _uuid = const Uuid();

  List<Budget> get budgets => _budgets;
  bool get isLoading => _isLoading;

  /// Overall monthly budget
  Budget? get overallBudget {
    final now = DateTime.now();
    return _budgets.firstWhere(
      (b) => b.isOverall && b.month == now.month && b.year == now.year,
      orElse: () => Budget(
        id: '',
        userId: _userId ?? '',
        limit: 0,
        month: now.month,
        year: now.year,
        createdAt: now,
      ),
    );
  }

  void updateUser(String? userId) {
    if (_userId != userId) {
      _userId = userId;
      if (userId != null) loadBudgets();
    }
  }

  Future<void> loadBudgets() async {
    if (_userId == null) return;
    _isLoading = true;
    notifyListeners();

    final now = DateTime.now();
    _budgets = await DatabaseService.getBudgets(_userId!, now.month, now.year);
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> setBudget({
    String? categoryId,
    String? categoryName,
    required double limit,
    int? month,
    int? year,
  }) async {
    if (_userId == null) return false;
    final now = DateTime.now();
    final m = month ?? now.month;
    final y = year ?? now.year;

    try {
      // Check if budget exists for this category and month
      final existingIndex = _budgets.indexWhere(
        (b) => b.categoryId == categoryId && b.month == m && b.year == y,
      );

      if (existingIndex != -1) {
        final updated = _budgets[existingIndex].copyWith(limit: limit);
        await DatabaseService.updateBudget(updated);
        _budgets[existingIndex] = updated;
      } else {
        final budget = Budget(
          id: _uuid.v4(),
          userId: _userId!,
          categoryId: categoryId,
          categoryName: categoryName,
          limit: limit,
          month: m,
          year: y,
          createdAt: now,
        );
        await DatabaseService.insertBudget(budget);
        _budgets.add(budget);
      }
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Update spent amount for a category
  Future<void> updateSpent(String? categoryId, double totalSpent) async {
    final now = DateTime.now();
    final index = _budgets.indexWhere(
      (b) =>
          b.categoryId == categoryId &&
          b.month == now.month &&
          b.year == now.year,
    );
    if (index != -1) {
      final updated = _budgets[index].copyWith(spent: totalSpent);
      await DatabaseService.updateBudget(updated);
      _budgets[index] = updated;
      notifyListeners();
    }
  }

  Future<bool> deleteBudget(String id) async {
    try {
      await DatabaseService.deleteBudget(id);
      _budgets.removeWhere((b) => b.id == id);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
