import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/transaction.dart' as model;
import '../models/category.dart';
import '../models/budget.dart';
import '../models/user.dart';

/// Local SQLite database service for offline-first data storage
class DatabaseService {
  static const String _dbName = 'smart_expense_tracker.db';
  static const int _dbVersion = 1;

  static Database? _database;

  // Table names
  static const String _transactionsTable = 'transactions';
  static const String _categoriesTable = 'categories';
  static const String _budgetsTable = 'budgets';
  static const String _usersTable = 'users';

  /// Get singleton database instance
  static Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// Initialize the database
  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create all database tables
  static Future<void> _createTables(Database db, int version) async {
    // Transactions table
    await db.execute('''
      CREATE TABLE $_transactionsTable (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT NOT NULL,
        categoryName TEXT NOT NULL,
        categoryIcon TEXT NOT NULL,
        categoryColor INTEGER NOT NULL,
        type TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        recurringFrequency TEXT NOT NULL DEFAULT 'none',
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Create indexes for common queries
    await db.execute(
        'CREATE INDEX idx_transactions_userId ON $_transactionsTable(userId)');
    await db.execute(
        'CREATE INDEX idx_transactions_date ON $_transactionsTable(date)');
    await db.execute(
        'CREATE INDEX idx_transactions_categoryId ON $_transactionsTable(categoryId)');

    // Categories table
    await db.execute('''
      CREATE TABLE $_categoriesTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        isCustom INTEGER NOT NULL DEFAULT 0,
        userId TEXT
      )
    ''');

    // Budgets table
    await db.execute('''
      CREATE TABLE $_budgetsTable (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        categoryId TEXT,
        categoryName TEXT,
        "limit" REAL NOT NULL,
        spent REAL NOT NULL DEFAULT 0.0,
        month INTEGER NOT NULL,
        year INTEGER NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    // Users table for local caching
    await db.execute('''
      CREATE TABLE $_usersTable (
        uid TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        displayName TEXT,
        photoUrl TEXT,
        currency TEXT NOT NULL DEFAULT 'USD',
        isDarkMode INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');

    // Insert default categories
    for (final category in DefaultCategories.all) {
      await db.insert(_categoriesTable, category.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  static Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here in future versions
  }

  // ─── TRANSACTION CRUD ────────────────────────────────────────────────────────

  /// Insert a new transaction
  static Future<void> insertTransaction(model.Transaction tx) async {
    final db = await database;
    await db.insert(_transactionsTable, tx.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Update an existing transaction
  static Future<void> updateTransaction(model.Transaction tx) async {
    final db = await database;
    await db.update(
      _transactionsTable,
      tx.toMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  /// Delete a transaction by ID
  static Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete(_transactionsTable, where: 'id = ?', whereArgs: [id]);
  }

  /// Get all transactions for a user
  static Future<List<model.Transaction>> getTransactions(String userId) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => model.Transaction.fromMap(map)).toList();
  }

  /// Get transactions filtered by date range
  static Future<List<model.Transaction>> getTransactionsByDateRange(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'userId = ? AND date >= ? AND date <= ?',
      whereArgs: [
        userId,
        startDate.toIso8601String(),
        endDate.toIso8601String()
      ],
      orderBy: 'date DESC',
    );
    return maps.map((map) => model.Transaction.fromMap(map)).toList();
  }

  /// Get transactions filtered by category
  static Future<List<model.Transaction>> getTransactionsByCategory(
    String userId,
    String categoryId,
  ) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'userId = ? AND categoryId = ?',
      whereArgs: [userId, categoryId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => model.Transaction.fromMap(map)).toList();
  }

  /// Search transactions by note
  static Future<List<model.Transaction>> searchTransactions(
    String userId,
    String query,
  ) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'userId = ? AND (note LIKE ? OR categoryName LIKE ?)',
      whereArgs: [userId, '%$query%', '%$query%'],
      orderBy: 'date DESC',
    );
    return maps.map((map) => model.Transaction.fromMap(map)).toList();
  }

  /// Get total income for a user in a month
  static Future<double> getTotalIncome(
      String userId, int month, int year) async {
    final db = await database;
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total 
      FROM $_transactionsTable 
      WHERE userId = ? AND type = 'income' AND date >= ? AND date <= ?
    ''', [userId, startDate.toIso8601String(), endDate.toIso8601String()]);

    return (result.first['total'] as num).toDouble();
  }

  /// Get total expenses for a user in a month
  static Future<double> getTotalExpenses(
      String userId, int month, int year) async {
    final db = await database;
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total 
      FROM $_transactionsTable 
      WHERE userId = ? AND type = 'expense' AND date >= ? AND date <= ?
    ''', [userId, startDate.toIso8601String(), endDate.toIso8601String()]);

    return (result.first['total'] as num).toDouble();
  }

  /// Get category-wise expense totals for a month
  static Future<Map<String, double>> getCategoryExpenses(
    String userId,
    int month,
    int year,
  ) async {
    final db = await database;
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final results = await db.rawQuery('''
      SELECT categoryName, SUM(amount) as total 
      FROM $_transactionsTable 
      WHERE userId = ? AND type = 'expense' AND date >= ? AND date <= ?
      GROUP BY categoryName
    ''', [userId, startDate.toIso8601String(), endDate.toIso8601String()]);

    final Map<String, double> map = {};
    for (final row in results) {
      map[row['categoryName'] as String] = (row['total'] as num).toDouble();
    }
    return map;
  }

  /// Get monthly totals for last N months (for bar chart)
  static Future<List<Map<String, dynamic>>> getMonthlyTotals(
    String userId,
    int months,
  ) async {
    final db = await database;
    final now = DateTime.now();
    final List<Map<String, dynamic>> result = [];

    for (int i = months - 1; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final income = await getTotalIncome(userId, date.month, date.year);
      final expenses = await getTotalExpenses(userId, date.month, date.year);
      result.add({
        'month': date.month,
        'year': date.year,
        'income': income,
        'expenses': expenses,
      });
    }
    return result;
  }

  // ─── CATEGORY CRUD ───────────────────────────────────────────────────────────

  static Future<void> insertCategory(Category category) async {
    final db = await database;
    await db.insert(_categoriesTable, category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> updateCategory(Category category) async {
    final db = await database;
    await db.update(_categoriesTable, category.toMap(),
        where: 'id = ?', whereArgs: [category.id]);
  }

  static Future<void> deleteCategory(String id) async {
    final db = await database;
    await db.delete(_categoriesTable, where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Category>> getCategories({String? userId}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;

    if (userId != null) {
      maps = await db.query(
        _categoriesTable,
        where: 'userId IS NULL OR userId = ?',
        whereArgs: [userId],
      );
    } else {
      maps = await db.query(_categoriesTable, where: 'userId IS NULL');
    }
    return maps.map((map) => Category.fromMap(map)).toList();
  }

  // ─── BUDGET CRUD ─────────────────────────────────────────────────────────────

  static Future<void> insertBudget(Budget budget) async {
    final db = await database;
    await db.insert(_budgetsTable, budget.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> updateBudget(Budget budget) async {
    final db = await database;
    await db.update(_budgetsTable, budget.toMap(),
        where: 'id = ?', whereArgs: [budget.id]);
  }

  static Future<void> deleteBudget(String id) async {
    final db = await database;
    await db.delete(_budgetsTable, where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Budget>> getBudgets(
      String userId, int month, int year) async {
    final db = await database;
    final maps = await db.query(
      _budgetsTable,
      where: 'userId = ? AND month = ? AND year = ?',
      whereArgs: [userId, month, year],
    );
    return maps.map((map) => Budget.fromMap(map)).toList();
  }

  // ─── USER CACHE ──────────────────────────────────────────────────────────────

  static Future<void> cacheUser(AppUser user) async {
    final db = await database;
    await db.insert(_usersTable, user.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<AppUser?> getCachedUser(String uid) async {
    final db = await database;
    final maps =
        await db.query(_usersTable, where: 'uid = ?', whereArgs: [uid]);
    if (maps.isEmpty) return null;
    return AppUser.fromMap(maps.first);
  }

  /// Delete all data for a user (for logout/account deletion)
  static Future<void> clearUserData(String userId) async {
    final db = await database;
    await db
        .delete(_transactionsTable, where: 'userId = ?', whereArgs: [userId]);
    await db.delete(_budgetsTable, where: 'userId = ?', whereArgs: [userId]);
    await db.delete(_categoriesTable, where: 'userId = ?', whereArgs: [userId]);
    await db.delete(_usersTable, where: 'uid = ?', whereArgs: [userId]);
  }
}
