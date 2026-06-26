import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/transaction.dart';
import '../../providers/expense_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/category_provider.dart';
import '../../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';
import '../widgets/filter_sheet.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FilterSheet(),
    );
  }

  void _onDelete(String transactionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
            'Are you sure you want to delete this transaction?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<ExpenseProvider>().deleteTransaction(transactionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expenses = context.watch<ExpenseProvider>();
    final settings = context.watch<SettingsProvider>();

    // Group transactions by date
    final grouped = _groupByDate(expenses.transactions);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  if (_isSearching) ...[
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Search transactions...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              context
                                  .read<ExpenseProvider>()
                                  .setSearchQuery(null);
                              setState(() => _isSearching = false);
                            },
                          ),
                        ),
                        onChanged: (val) => context
                            .read<ExpenseProvider>()
                            .setSearchQuery(val),
                      ),
                    ),
                  ] else ...[
                    Text('Transactions',
                        style: theme.textTheme.headlineMedium),
                    const Spacer(),
                    IconButton(
                      onPressed: () =>
                          setState(() => _isSearching = true),
                      icon: const Icon(Icons.search_rounded),
                    ),
                    IconButton(
                      onPressed: _showFilterSheet,
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ],
                ],
              ),
            ),

            // Summary chips
            if (!_isSearching)
              _buildSummaryRow(context, expenses, settings),

            const SizedBox(height: 8),

            // Transaction list
            Expanded(
              child: expenses.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : grouped.isEmpty
                      ? _buildEmptyState(theme)
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: grouped.length,
                          itemBuilder: (context, index) {
                            final entry = grouped.entries.elementAt(index);
                            return _buildDateGroup(
                              context,
                              entry.key,
                              entry.value,
                              settings,
                              index,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    ExpenseProvider expenses,
    SettingsProvider settings,
  ) {
    final total = expenses.transactions.length;
    final totalExpense = expenses.transactions
        .where((t) => t.isExpense)
        .fold(0.0, (s, t) => s + t.amount);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          _SummaryChip(
              label: '$total transactions',
              icon: Icons.receipt_long_rounded),
          const SizedBox(width: 8),
          _SummaryChip(
            label:
                '${settings.currencySymbol}${totalExpense.toStringAsFixed(0)} total',
            icon: Icons.arrow_downward_rounded,
            color: AppTheme.expenseColor,
          ),
        ],
      ),
    );
  }

  Widget _buildDateGroup(
    BuildContext context,
    String dateLabel,
    List<Transaction> transactions,
    SettingsProvider settings,
    int groupIndex,
  ) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(dateLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onBackground.withOpacity(0.5),
            )),
        const SizedBox(height: 8),
        ...transactions.asMap().entries.map((e) {
          return Dismissible(
            key: Key(e.value.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.delete_rounded,
                  color: AppTheme.errorColor),
            ),
            confirmDismiss: (_) async {
              _onDelete(e.value.id);
              return false;
            },
            child: TransactionTile(
              transaction: e.value,
              currencySymbol: settings.currencySymbol,
              onTap: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AddTransactionSheet(
                  existingTransaction: e.value,
                ),
              ),
            )
                .animate(
                    delay: Duration(
                        milliseconds: (groupIndex * 50) + (e.key * 30)))
                .fadeIn()
                .slideX(begin: 0.1),
          );
        }),
      ],
    );
  }

  Map<String, List<Transaction>> _groupByDate(List<Transaction> txns) {
    final Map<String, List<Transaction>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final tx in txns) {
      final txDate = DateTime(tx.date.year, tx.date.month, tx.date.day);
      String label;

      if (txDate == today) {
        label = 'Today';
      } else if (txDate == yesterday) {
        label = 'Yesterday';
      } else {
        final diff = today.difference(txDate).inDays;
        if (diff < 7) {
          label = '${diff}d ago';
        } else {
          label =
              '${txDate.day} ${_monthName(txDate.month)} ${txDate.year}';
        }
      }

      grouped.putIfAbsent(label, () => []).add(tx);
    }
    return grouped;
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text('No transactions found', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onBackground.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;

  const _SummaryChip({
    required this.label,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.primaryColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c,
            ),
          ),
        ],
      ),
    );
  }
}
