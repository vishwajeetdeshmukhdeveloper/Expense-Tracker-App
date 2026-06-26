import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/budget.dart';
import '../../providers/budget_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/category_provider.dart';
import '../../theme/app_theme.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  void _showSetBudgetDialog({Budget? existing, String? categoryId, String? categoryName}) {
    final controller = TextEditingController(
      text: existing?.limit.toStringAsFixed(0) ?? '',
    );
    final settings = context.read<SettingsProvider>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          categoryName != null
              ? 'Set Budget for $categoryName'
              : 'Set Overall Budget',
        ),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Budget Amount',
            prefixText: '${settings.currencySymbol} ',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(controller.text);
              if (amount == null || amount <= 0) return;

              await context.read<BudgetProvider>().setBudget(
                    categoryId: categoryId,
                    categoryName: categoryName,
                    limit: amount,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budgetProvider = context.watch<BudgetProvider>();
    final expenses = context.watch<ExpenseProvider>();
    final settings = context.watch<SettingsProvider>();
    final categories = context.watch<CategoryProvider>().categories;

    final categoryExpenses = expenses.categoryExpenses;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budget', style: theme.textTheme.headlineMedium),
                    TextButton.icon(
                      onPressed: () => _showSetBudgetDialog(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Overall'),
                    ),
                  ],
                ),
              ),
            ),

            // Overall budget card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _OverallBudgetCard(
                  budget: budgetProvider.overallBudget,
                  spent: expenses.currentMonthExpenses,
                  currencySymbol: settings.currencySymbol,
                  onEdit: () => _showSetBudgetDialog(
                    existing: budgetProvider.overallBudget,
                  ),
                ).animate().fadeIn().slideY(begin: 0.2),
              ),
            ),

            // Category budgets
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Category Budgets',
                        style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final cat = categories[index];
                  final spent = categoryExpenses[cat.name] ?? 0;
                  final budget = budgetProvider.budgets.firstWhere(
                    (b) => b.categoryId == cat.id,
                    orElse: () => Budget(
                      id: '',
                      userId: '',
                      categoryId: cat.id,
                      categoryName: cat.name,
                      limit: 0,
                      month: DateTime.now().month,
                      year: DateTime.now().year,
                      createdAt: DateTime.now(),
                    ),
                  );

                  return Padding(
                    padding:
                        const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _CategoryBudgetCard(
                      categoryIcon: cat.icon,
                      categoryName: cat.name,
                      categoryColor: Color(cat.color),
                      limit: budget.limit,
                      spent: spent,
                      currencySymbol: settings.currencySymbol,
                      onSetBudget: () => _showSetBudgetDialog(
                        existing: budget.id.isNotEmpty ? budget : null,
                        categoryId: cat.id,
                        categoryName: cat.name,
                      ),
                    )
                        .animate(
                            delay: Duration(
                                milliseconds: index * 50))
                        .fadeIn()
                        .slideX(begin: 0.1),
                  );
                },
                childCount: categories.length,
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

class _OverallBudgetCard extends StatelessWidget {
  final Budget? budget;
  final double spent;
  final String currencySymbol;
  final VoidCallback onEdit;

  const _OverallBudgetCard({
    required this.budget,
    required this.spent,
    required this.currencySymbol,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final limit = budget?.limit ?? 0;
    final usage = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    final isExceeded = limit > 0 && spent > limit;
    final color = isExceeded ? AppTheme.errorColor : AppTheme.primaryColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.9),
            color.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '📊 Monthly Budget',
                style: TextStyle(
                    color: Colors.white70, fontSize: 14),
              ),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            limit > 0
                ? '$currencySymbol${limit.toStringAsFixed(0)}'
                : 'Not set',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Spent: $currencySymbol${spent.toStringAsFixed(0)}  ·  '
            'Remaining: $currencySymbol${(limit - spent).toStringAsFixed(0)}',
            style:
                const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          if (limit > 0) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: usage,
                minHeight: 8,
                backgroundColor: Colors.white.withOpacity(0.2),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${(usage * 100).toStringAsFixed(0)}% used',
              style: const TextStyle(
                  color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  final String categoryIcon;
  final String categoryName;
  final Color categoryColor;
  final double limit;
  final double spent;
  final String currencySymbol;
  final VoidCallback onSetBudget;

  const _CategoryBudgetCard({
    required this.categoryIcon,
    required this.categoryName,
    required this.categoryColor,
    required this.limit,
    required this.spent,
    required this.currencySymbol,
    required this.onSetBudget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLimit = limit > 0;
    final usage = hasLimit ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    final isExceeded = hasLimit && spent > limit;
    final progressColor = isExceeded
        ? AppTheme.errorColor
        : usage >= 0.8
            ? AppTheme.warningColor
            : categoryColor;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.onBackground.withOpacity(0.06),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(categoryIcon,
                      style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(categoryName,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontSize: 14)),
                    Text(
                      hasLimit
                          ? '$currencySymbol${spent.toStringAsFixed(0)} / $currencySymbol${limit.toStringAsFixed(0)}'
                          : 'No budget set  ·  $currencySymbol${spent.toStringAsFixed(0)} spent',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (isExceeded)
                const Text('🚨', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onSetBudget,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: categoryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    hasLimit ? 'Edit' : 'Set',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: categoryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (hasLimit) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: usage,
                minHeight: 6,
                backgroundColor:
                    progressColor.withOpacity(0.15),
                valueColor:
                    AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
