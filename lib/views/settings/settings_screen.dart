import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/category_provider.dart';
import '../../theme/app_theme.dart';
import '../../services/export_service.dart';
import '../auth/login_screen.dart';
import 'category_management_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            Text('Settings', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 24),
            _buildProfileSection(context, auth, theme),
            const SizedBox(height: 24),
            _SectionHeader(title: 'Appearance'),
            _SettingsTile(
              icon: themeProvider.isDarkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              title: 'Dark Mode',
              subtitle: themeProvider.isDarkMode ? 'Enabled' : 'Disabled',
              trailing: Switch(
                value: themeProvider.isDarkMode,
                onChanged: (_) => themeProvider.toggleTheme(),
                activeColor: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(title: 'Preferences'),
            _SettingsTile(
              icon: Icons.currency_exchange_rounded,
              title: 'Currency',
              subtitle: '${settings.currency} (${settings.currencySymbol})',
              onTap: () => _showCurrencyPicker(context, settings),
            ),
            _SettingsTile(
              icon: Icons.notifications_outlined,
              title: 'Daily Reminder',
              subtitle: settings.notificationsEnabled
                  ? 'Enabled at ${settings.reminderHour}:00'
                  : 'Disabled',
              trailing: Switch(
                value: settings.notificationsEnabled,
                onChanged: (val) => settings.setNotificationsEnabled(val),
                activeColor: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(title: 'Categories'),
            _SettingsTile(
              icon: Icons.category_rounded,
              title: 'Manage Categories',
              subtitle: 'Add or edit expense categories',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CategoryManagementScreen(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(title: 'Data'),
            _SettingsTile(
              icon: Icons.picture_as_pdf_rounded,
              title: 'Export to PDF',
              subtitle: 'Download your expense report',
              onTap: () => _exportPDF(context),
            ),
            _SettingsTile(
              icon: Icons.table_chart_rounded,
              title: 'Export to Excel',
              subtitle: 'Download spreadsheet',
              onTap: () => _exportExcel(context),
            ),
            const SizedBox(height: 16),
            _SectionHeader(title: 'Account'),
            _SettingsTile(
              icon: Icons.info_outline_rounded,
              title: 'App Version',
              subtitle: '1.0.0',
            ),
            _SettingsTile(
              icon: Icons.logout_rounded,
              title: 'Sign Out',
              subtitle: auth.currentUser?.email ?? '',
              iconColor: AppTheme.errorColor,
              onTap: () => _confirmSignOut(context),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(
    BuildContext context,
    AuthProvider auth,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppTheme.primaryColor,
            child: Text(
              auth.currentUser?.initials ?? '?',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.currentUser?.displayName ?? 'User',
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  auth.currentUser?.email ?? '',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _showEditNameDialog(context, auth),
            icon: const Icon(Icons.edit_rounded, size: 20),
            color: AppTheme.primaryColor,
            tooltip: 'Edit name',
          ),
        ],
      ),
    );
  }

  Future<void> _showEditNameDialog(
      BuildContext context, AuthProvider auth) async {
    final controller = TextEditingController(
      text: auth.currentUser?.displayName ?? '',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Display Name',
              hintText: 'Enter your name',
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Name cannot be empty';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              final success =
                  await auth.updateDisplayName(controller.text.trim());
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Name updated successfully'
                        : 'Failed to update name'),
                    backgroundColor:
                        success ? AppTheme.secondaryColor : AppTheme.errorColor,
                  ),
                );
              }
            },
            child: const Text('Save',
                style: TextStyle(color: AppTheme.primaryColor)),
          ),
        ],
      ),
    );
  }

  void _showCurrencyPicker(BuildContext context, SettingsProvider settings) {
    const currencies = [
      ('INR', '₹', 'Indian Rupee'),
      ('USD', '\$', 'US Dollar'),
      ('EUR', '€', 'Euro'),
      ('GBP', '£', 'British Pound'),
      ('JPY', '¥', 'Japanese Yen'),
      ('AUD', 'A\$', 'Australian Dollar'),
      ('CAD', 'C\$', 'Canadian Dollar'),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Currency',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            ...currencies.map(
              (c) => ListTile(
                leading: Text(c.$2,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                title: Text(c.$1),
                subtitle: Text(c.$3),
                trailing: settings.currency == c.$1
                    ? const Icon(Icons.check_rounded,
                        color: AppTheme.primaryColor)
                    : null,
                onTap: () {
                  settings.setCurrency(c.$1);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPDF(BuildContext context) async {
    final expenses = context.read<ExpenseProvider>();
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    try {
      await ExportService.exportToPDF(
        transactions: expenses.allTransactions,
        currency: settings.currencySymbol,
        userName:
            auth.currentUser?.displayName ?? auth.currentUser?.email ?? 'User',
        startDate: DateTime.now().subtract(const Duration(days: 30)),
        endDate: DateTime.now(),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _exportExcel(BuildContext context) async {
    final expenses = context.read<ExpenseProvider>();
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    try {
      await ExportService.exportToExcel(
        transactions: expenses.allTransactions,
        currency: settings.currencySymbol,
        userName:
            auth.currentUser?.displayName ?? auth.currentUser?.email ?? 'User',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out',
                style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().signOut();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color:
                  Theme.of(context).colorScheme.onBackground.withOpacity(0.4),
            ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: (iconColor ?? AppTheme.primaryColor).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child:
              Icon(icon, color: iconColor ?? AppTheme.primaryColor, size: 20),
        ),
        title: Text(title,
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 15)),
        subtitle: subtitle != null
            ? Text(subtitle!, style: theme.textTheme.bodySmall)
            : null,
        trailing: trailing ??
            (onTap != null
                ? Icon(Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: theme.colorScheme.onBackground.withOpacity(0.4))
                : null),
        onTap: onTap,
      ),
    );
  }
}
