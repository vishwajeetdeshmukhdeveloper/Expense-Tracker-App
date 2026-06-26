import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/settings_provider.dart';
import '../../models/transaction.dart';
import '../../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/balance_card.dart';
import '../widgets/insight_card.dart';
import '../widgets/budget_progress_card.dart';
import '../expenses/transaction_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpenseProvider>().loadTransactions();
      context.read<BudgetProvider>().loadBudgets();
    });
  }

  Future<void> _onRefresh() async {
    await context.read<ExpenseProvider>().loadTransactions();
    await context.read<BudgetProvider>().loadBudgets();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final expenses = context.watch<ExpenseProvider>();
    final settings = context.watch<SettingsProvider>();
    final budget = context.watch<BudgetProvider>();

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppTheme.primaryColor,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: _buildHeader(context, auth, theme),
            ),

            // Balance Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: BalanceCard(
                  totalBalance: expenses.totalBalance,
                  totalIncome: expenses.currentMonthIncome,
                  totalExpenses: expenses.currentMonthExpenses,
                  currencySymbol: settings.currencySymbol,
                ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // Budget progress (if set)
            if (budget.overallBudget != null &&
                budget.overallBudget!.limit > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: BudgetProgressCard(
                    budget: budget.overallBudget!,
                    currencySymbol: settings.currencySymbol,
                    spent: expenses.currentMonthExpenses,
                  ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // Smart Insights
            if (expenses.insights.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Smart Insights',
                          style: theme.textTheme.titleLarge),
                      const Text('✨',
                          style: TextStyle(fontSize: 18)),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: expenses.insights.length,
                    itemBuilder: (context, index) {
                      return InsightCard(
                        insight: expenses.insights[index],
                      )
                          .animate(delay: Duration(milliseconds: index * 80))
                          .fadeIn()
                          .slideX(begin: 0.2);
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],

            // Recent Transactions header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent Transactions',
                        style: theme.textTheme.titleLarge),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TransactionListScreen(),
                        ),
                      ),
                      child: const Text('See All'),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // Loading state
            if (expenses.isLoading)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                ),
              )
            else if (expenses.recentTransactions.isEmpty)
              SliverToBoxAdapter(
                child: _buildEmptyState(theme),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final tx = expenses.recentTransactions[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TransactionTile(
                        transaction: tx,
                        currencySymbol: settings.currencySymbol,
                      )
                          .animate(
                              delay: Duration(milliseconds: 50 * index))
                          .fadeIn()
                          .slideX(begin: 0.1),
                    );
                  },
                  childCount: expenses.recentTransactions.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
      BuildContext context, AuthProvider auth, ThemeData theme) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    final firstName =
        auth.currentUser?.displayName?.split(' ').first ??
            auth.currentUser?.email?.split('@').first ??
            'there';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: MediaQuery.of(context).padding.top + 16,
        bottom: 16,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting,',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onBackground.withOpacity(0.6),
                ),
              ),
              Text(
                firstName,
                style: theme.textTheme.headlineLarge,
              ),
            ],
          ),
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.primaryColor,
            child: Text(
              auth.currentUser?.initials ?? '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          const Text('💸', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(
            'No transactions yet',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add your first transaction',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onBackground.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
