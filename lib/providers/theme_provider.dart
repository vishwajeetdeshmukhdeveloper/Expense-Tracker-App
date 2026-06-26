import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/category.dart';
import '../services/database_service.dart';
import 'package:uuid/uuid.dart';

// ─── Theme Provider ───────────────────────────────────────────────────────────

/// Manages dark/light mode state
class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'isDarkMode';
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool(_themeKey);
    if (isDark != null) {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      notifyListeners();
    }
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, _themeMode == ThemeMode.dark);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, mode == ThemeMode.dark);
    notifyListeners();
  }
}

// ─── Settings Provider ────────────────────────────────────────────────────────

/// Manages app-wide settings
class SettingsProvider extends ChangeNotifier {
  static const String _currencyKey = 'currency';
  static const String _notificationsKey = 'notifications';
  static const String _reminderHourKey = 'reminderHour';

  String _currency = 'INR';
  bool _notificationsEnabled = true;
  int _reminderHour = 20; // 8 PM

  String get currency => _currency;
  bool get notificationsEnabled => _notificationsEnabled;
  int get reminderHour => _reminderHour;

  String get currencySymbol {
    const symbols = {
      'USD': '\$',
      'EUR': '€',
      'GBP': '£',
      'INR': '₹',
      'JPY': '¥',
      'AUD': 'A\$',
      'CAD': 'C\$',
    };
    return symbols[_currency] ?? _currency;
  }

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _currency = prefs.getString(_currencyKey) ?? 'INR';
    _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
    _reminderHour = prefs.getInt(_reminderHourKey) ?? 20;
    notifyListeners();
  }

  Future<void> setCurrency(String currency) async {
    _currency = currency;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyKey, currency);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsKey, enabled);
    notifyListeners();
  }

  Future<void> setReminderHour(int hour) async {
    _reminderHour = hour;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_reminderHourKey, hour);
    notifyListeners();
  }

  /// Format amount with currency symbol
  String formatAmount(double amount) {
    final symbol = currencySymbol;
    if (amount >= 1000000) {
      return '$symbol${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '$symbol${(amount / 1000).toStringAsFixed(1)}K';
    }
    return '$symbol${amount.toStringAsFixed(2)}';
  }
}

// ─── Category Provider ────────────────────────────────────────────────────────

/// Manages expense categories
class CategoryProvider extends ChangeNotifier {
  List<Category> _categories = [];
  bool _isLoaded = false;
  final _uuid = const Uuid();

  List<Category> get categories => _categories;
  List<Category> get customCategories =>
      _categories.where((c) => c.isCustom).toList();

  Future<void> loadCategories({String? userId}) async {
    if (_isLoaded && userId == null) return;
    _categories = await DatabaseService.getCategories(userId: userId);
    if (_categories.isEmpty) {
      _categories = DefaultCategories.all;
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<bool> addCategory({
    required String name,
    required String icon,
    required int color,
    required String userId,
  }) async {
    try {
      final category = Category(
        id: _uuid.v4(),
        name: name,
        icon: icon,
        color: color,
        isCustom: true,
        userId: userId,
      );
      await DatabaseService.insertCategory(category);
      _categories.add(category);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateCategory(Category category) async {
    try {
      await DatabaseService.updateCategory(category);
      final index = _categories.indexWhere((c) => c.id == category.id);
      if (index != -1) {
        _categories[index] = category;
        notifyListeners();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCategory(String id) async {
    try {
      await DatabaseService.deleteCategory(id);
      _categories.removeWhere((c) => c.id == id);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Category? findById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }
}
