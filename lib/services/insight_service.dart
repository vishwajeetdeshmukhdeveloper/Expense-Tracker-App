import '../models/transaction.dart';
import '../models/insight.dart';

/// Analyzes transaction data to generate smart spending insights
class InsightService {
  /// Generate insights by comparing current month vs previous month
  static List<Insight> generateInsights(
    List<Transaction> currentMonthTxns,
    List<Transaction> previousMonthTxns,
    double monthlyBudget,
  ) {
    final insights = <Insight>[];

    final currentExpenses =
        currentMonthTxns.where((t) => t.isExpense).toList();
    final previousExpenses =
        previousMonthTxns.where((t) => t.isExpense).toList();

    final currentTotal =
        currentExpenses.fold(0.0, (sum, t) => sum + t.amount);
    final previousTotal =
        previousExpenses.fold(0.0, (sum, t) => sum + t.amount);

    // 1. Overall spending trend
    if (previousTotal > 0) {
      final change = ((currentTotal - previousTotal) / previousTotal) * 100;
      if (change > 10) {
        insights.add(Insight(
          id: 'overall_increase',
          title: 'Spending Increased',
          description:
              'You spent ${change.abs().toStringAsFixed(0)}% more this month compared to last month.',
          type: InsightType.overspending,
          percentageChange: change,
          emoji: '📈',
        ));
      } else if (change < -10) {
        insights.add(Insight(
          id: 'overall_decrease',
          title: 'Great Savings!',
          description:
              'You spent ${change.abs().toStringAsFixed(0)}% less this month. Keep it up!',
          type: InsightType.saving,
          percentageChange: change,
          emoji: '🎉',
        ));
      }
    }

    // 2. Category-wise analysis
    final currentByCategory = _groupByCategory(currentExpenses);
    final previousByCategory = _groupByCategory(previousExpenses);

    for (final entry in currentByCategory.entries) {
      final category = entry.key;
      final currentCatTotal = entry.value;
      final previousCatTotal = previousByCategory[category] ?? 0;

      if (previousCatTotal > 0) {
        final change =
            ((currentCatTotal - previousCatTotal) / previousCatTotal) * 100;

        if (change > 25) {
          insights.add(Insight(
            id: 'cat_increase_$category',
            title: '$category Spending Up',
            description:
                'You spent ${change.toStringAsFixed(0)}% more on $category this month.',
            type: InsightType.overspending,
            percentageChange: change,
            categoryName: category,
            emoji: '⚠️',
          ));
        } else if (change < -20 && previousCatTotal > 500) {
          insights.add(Insight(
            id: 'cat_decrease_$category',
            title: 'Saved on $category',
            description:
                'Great job! You cut $category expenses by ${change.abs().toStringAsFixed(0)}%.',
            type: InsightType.saving,
            percentageChange: change,
            categoryName: category,
            emoji: '✅',
          ));
        }
      }
    }

    // 3. Top spending category
    if (currentByCategory.isNotEmpty) {
      final topCategory = currentByCategory.entries
          .reduce((a, b) => a.value > b.value ? a : b);
      final percentage = currentTotal > 0
          ? (topCategory.value / currentTotal * 100)
          : 0.0;

      if (percentage > 40) {
        insights.add(Insight(
          id: 'top_category',
          title: 'Top Spending: ${topCategory.key}',
          description:
              '${percentage.toStringAsFixed(0)}% of your spending goes to ${topCategory.key}. Consider reducing this.',
          type: InsightType.trend,
          categoryName: topCategory.key,
          emoji: '🏆',
        ));
      }
    }

    // 4. Budget insights
    if (monthlyBudget > 0) {
      final budgetUsage = currentTotal / monthlyBudget;
      if (budgetUsage > 0.9) {
        insights.add(Insight(
          id: 'budget_warning',
          title: 'Budget Alert',
          description:
              'You\'ve used ${(budgetUsage * 100).toStringAsFixed(0)}% of your monthly budget.',
          type: InsightType.budget,
          percentageChange: budgetUsage * 100,
          emoji: '🚨',
        ));
      }
    }

    // 5. Saving tips
    insights.addAll(_generateSavingTips(currentByCategory, currentTotal));

    // 6. Achievement check
    if (currentTotal < previousTotal * 0.8 && previousTotal > 0) {
      insights.add(Insight(
        id: 'achievement_saving',
        title: '🏅 Achievement Unlocked!',
        description: 'You saved more than 20% compared to last month!',
        type: InsightType.achievement,
        emoji: '🏅',
      ));
    }

    return insights.take(6).toList(); // Limit to 6 insights
  }

  /// Group transactions by category name
  static Map<String, double> _groupByCategory(List<Transaction> transactions) {
    final Map<String, double> map = {};
    for (final tx in transactions) {
      map[tx.categoryName] = (map[tx.categoryName] ?? 0) + tx.amount;
    }
    return map;
  }

  /// Generate personalized saving tips
  static List<Insight> _generateSavingTips(
    Map<String, double> categorySpending,
    double totalSpending,
  ) {
    final tips = <Insight>[];

    // Food tip
    final foodSpending = categorySpending.entries
        .where((e) => e.key.toLowerCase().contains('food'))
        .fold(0.0, (sum, e) => sum + e.value);

    if (foodSpending > totalSpending * 0.35) {
      tips.add(const Insight(
        id: 'tip_food',
        title: 'Meal Prep Tip',
        description:
            'Try cooking at home more. Meal prepping can save up to 40% on food expenses.',
        type: InsightType.tip,
        emoji: '🍳',
      ));
    }

    // Shopping tip
    final shoppingSpending = categorySpending.entries
        .where((e) => e.key.toLowerCase().contains('shopping'))
        .fold(0.0, (sum, e) => sum + e.value);

    if (shoppingSpending > totalSpending * 0.25) {
      tips.add(const Insight(
        id: 'tip_shopping',
        title: 'Shopping Smart',
        description:
            'Wait 24 hours before non-essential purchases. This reduces impulse buying.',
        type: InsightType.tip,
        emoji: '🛒',
      ));
    }

    // Entertainment tip
    final entertainmentSpending = categorySpending.entries
        .where((e) => e.key.toLowerCase().contains('entertainment'))
        .fold(0.0, (sum, e) => sum + e.value);

    if (entertainmentSpending > totalSpending * 0.2) {
      tips.add(const Insight(
        id: 'tip_entertainment',
        title: 'Free Activities',
        description:
            'Explore free local events, parks, and activities to reduce entertainment costs.',
        type: InsightType.tip,
        emoji: '🎪',
      ));
    }

    return tips;
  }

  /// Predict next month's expenses based on 3-month average
  static double predictNextMonthExpenses(
    List<double> lastThreeMonthsExpenses,
  ) {
    if (lastThreeMonthsExpenses.isEmpty) return 0;
    final avg = lastThreeMonthsExpenses.fold(0.0, (sum, e) => sum + e) /
        lastThreeMonthsExpenses.length;

    // Simple linear trend adjustment
    if (lastThreeMonthsExpenses.length >= 2) {
      final trend = lastThreeMonthsExpenses.last -
          lastThreeMonthsExpenses.first;
      return (avg + trend * 0.3).clamp(0, double.infinity);
    }
    return avg;
  }
}
