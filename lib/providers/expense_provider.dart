import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction.dart';
import '../models/insight.dart';
import '../services/database_service.dart';
import '../services/insight_service.dart';

enum LoadingState { idle, loading, loaded, error }

/// Manages all expense/income transactions
class ExpenseProvider extends ChangeNotifier {
  String? _userId;
  List<Transaction> _transactions = [];
  List<Transaction> _filteredTransactions = [];
  LoadingState _loadingState = LoadingState.idle;
  String? _errorMessage;

  // Filter state
  String? _searchQuery;
  String? _filterCategoryId;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  TransactionType? _filterType;

  // Cache for insights
  List<Insight> _insights = [];

  final _uuid = const Uuid();

  // ─── Getters ─────────────────────────────────────────────────────────────────

  List<Transaction> get transactions => _filteredTransactions;
  List<Transaction> get allTransactions => _transactions;
  LoadingState get loadingState => _loadingState;
  bool get isLoading => _loadingState == LoadingState.loading;
  String? get errorMessage => _errorMessage;
  List<Insight> get insights => _insights;

  /// Recent 5 transactions for dashboard
  List<Transaction> get recentTransactions =>
      _transactions.take(5).toList();

  /// Current month's transactions
  List<Transaction> get currentMonthTransactions {
    final now = DateTime.now();
    return _transactions.where((tx) {
      return tx.date.year == now.year && tx.date.month == now.month;
    }).toList();
  }

  /// Total balance (all income - all expenses)
  double get totalBalance {
    return _transactions.fold(0.0, (sum, tx) {
      return tx.isIncome ? sum + tx.amount : sum - tx.amount;
    });
  }

  /// Current month income
  double get currentMonthIncome {
    return currentMonthTransactions
        .where((tx) => tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Current month expenses
  double get currentMonthExpenses {
    return currentMonthTransactions
        .where((tx) => tx.isExpense)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Category-wise expense map for current month
  Map<String, double> get categoryExpenses {
    final map = <String, double>{};
    for (final tx in currentMonthTransactions.where((t) => t.isExpense)) {
      map[tx.categoryName] = (map[tx.categoryName] ?? 0) + tx.amount;
    }
    return map;
  }

  // ─── User Update ─────────────────────────────────────────────────────────────

  /// Called when user changes (login/logout)
  void updateUser(String? userId) {
    if (_userId != userId) {
      _userId = userId;
      if (userId != null) {
        loadTransactions();
      } else {
        _transactions = [];
        _filteredTransactions = [];
        notifyListeners();
      }
    }
  }

  // ─── Load Transactions ────────────────────────────────────────────────────────

  Future<void> loadTransactions() async {
    if (_userId == null) return;
    _loadingState = LoadingState.loading;
    notifyListeners();

    try {
      _transactions = await DatabaseService.getTransactions(_userId!);
      _applyFilters();
      _generateInsights();
      _loadingState = LoadingState.loaded;
    } catch (e) {
      _loadingState = LoadingState.error;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  // ─── Add Transaction ──────────────────────────────────────────────────────────

  Future<bool> addTransaction({
    required double amount,
    required String categoryId,
    required String categoryName,
    required String categoryIcon,
    required int categoryColor,
    required TransactionType type,
    required DateTime date,
    String? note,
    RecurringFrequency recurringFrequency = RecurringFrequency.none,
  }) async {
    if (_userId == null) return false;

    try {
      final now = DateTime.now();
      final tx = Transaction(
        id: _uuid.v4(),
        userId: _userId!,
        amount: amount,
        categoryId: categoryId,
        categoryName: categoryName,
        categoryIcon: categoryIcon,
        categoryColor: categoryColor,
        type: type,
        date: date,
        note: note,
        recurringFrequency: recurringFrequency,
        createdAt: now,
        updatedAt: now,
      );

      await DatabaseService.insertTransaction(tx);
      _transactions.insert(0, tx);
      _applyFilters();
      _generateInsights();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ─── Edit Transaction ─────────────────────────────────────────────────────────

  Future<bool> updateTransaction(Transaction updated) async {
    try {
      final tx = updated.copyWith(updatedAt: DateTime.now());
      await DatabaseService.updateTransaction(tx);

      final index = _transactions.indexWhere((t) => t.id == tx.id);
      if (index != -1) {
        _transactions[index] = tx;
        _applyFilters();
        _generateInsights();
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ─── Delete Transaction ───────────────────────────────────────────────────────

  Future<bool> deleteTransaction(String id) async {
    try {
      await DatabaseService.deleteTransaction(id);
      _transactions.removeWhere((t) => t.id == id);
      _applyFilters();
      _generateInsights();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ─── Filtering ────────────────────────────────────────────────────────────────

  void setSearchQuery(String? query) {
    _searchQuery = query?.isEmpty == true ? null : query;
    _applyFilters();
    notifyListeners();
  }

  void setFilterCategory(String? categoryId) {
    _filterCategoryId = categoryId;
    _applyFilters();
    notifyListeners();
  }

  void setFilterDateRange(DateTime? start, DateTime? end) {
    _filterStartDate = start;
    _filterEndDate = end;
    _applyFilters();
    notifyListeners();
  }

  void setFilterType(TransactionType? type) {
    _filterType = type;
    _applyFilters();
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = null;
    _filterCategoryId = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _filterType = null;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    _filteredTransactions = _transactions.where((tx) {
      // Search filter
      if (_searchQuery != null) {
        final query = _searchQuery!.toLowerCase();
        if (!tx.categoryName.toLowerCase().contains(query) &&
            !(tx.note?.toLowerCase().contains(query) ?? false)) {
          return false;
        }
      }

      // Category filter
      if (_filterCategoryId != null && tx.categoryId != _filterCategoryId) {
        return false;
      }

      // Date range filter
      if (_filterStartDate != null &&
          tx.date.isBefore(_filterStartDate!)) {
        return false;
      }
      if (_filterEndDate != null && tx.date.isAfter(_filterEndDate!)) {
        return false;
      }

      // Type filter
      if (_filterType != null && tx.type != _filterType) {
        return false;
      }

      return true;
    }).toList();
  }

  // ─── Monthly Data for Charts ──────────────────────────────────────────────────

  /// Get monthly totals for bar chart (last 6 months)
  Future<List<Map<String, dynamic>>> getMonthlyChartData() async {
    if (_userId == null) return [];
    return DatabaseService.getMonthlyTotals(_userId!, 6);
  }

  /// Get daily expenses for line chart (current month)
  Map<int, double> getDailyExpenses() {
    final now = DateTime.now();
    final Map<int, double> map = {};

    for (final tx in _transactions) {
      if (tx.isExpense &&
          tx.date.year == now.year &&
          tx.date.month == now.month) {
        map[tx.date.day] = (map[tx.date.day] ?? 0) + tx.amount;
      }
    }
    return map;
  }

  // ─── Insights Generation ─────────────────────────────────────────────────────

  void _generateInsights() {
    final now = DateTime.now();
    final prevMonth = DateTime(now.year, now.month - 1);

    final currentMonthTxns = _transactions.where((tx) {
      return tx.date.year == now.year && tx.date.month == now.month;
    }).toList();

    final prevMonthTxns = _transactions.where((tx) {
      return tx.date.year == prevMonth.year &&
          tx.date.month == prevMonth.month;
    }).toList();

    _insights = InsightService.generateInsights(
      currentMonthTxns,
      prevMonthTxns,
      0, // budget will be passed from budget provider
    );
  }

  // ─── Export ───────────────────────────────────────────────────────────────────

  List<Transaction> getTransactionsForExport({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return _transactions.where((tx) {
      if (startDate != null && tx.date.isBefore(startDate)) return false;
      if (endDate != null && tx.date.isAfter(endDate)) return false;
      return true;
    }).toList();
  }
}
