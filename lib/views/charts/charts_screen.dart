import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../providers/expense_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/app_theme.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _touchedPieIndex = -1;
  List<Map<String, dynamic>> _monthlyData = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadMonthlyData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMonthlyData() async {
    final data =
        await context.read<ExpenseProvider>().getMonthlyChartData();
    if (mounted) setState(() => _monthlyData = data);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expenses = context.watch<ExpenseProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Text('Analytics', style: theme.textTheme.headlineMedium),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Category'),
                Tab(text: 'Monthly'),
                Tab(text: 'Trend'),
              ],
              labelStyle: const TextStyle(fontWeight: FontWeight.w600),
              indicatorColor: AppTheme.primaryColor,
              labelColor: AppTheme.primaryColor,
              unselectedLabelColor: Colors.grey,
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPieChart(context, expenses, settings, theme),
                  _buildBarChart(context, theme, settings),
                  _buildLineChart(context, expenses, theme, settings),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Pie Chart ───────────────────────────────────────────────────────────────
  Widget _buildPieChart(
    BuildContext context,
    ExpenseProvider expenses,
    SettingsProvider settings,
    ThemeData theme,
  ) {
    final data = expenses.categoryExpenses;

    if (data.isEmpty) {
      return _buildEmptyChart(theme, 'No expense data this month');
    }

    final total = data.values.fold(0.0, (a, b) => a + b);
    final colors = AppTheme.categoryColors;
    final entries = data.entries.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          SizedBox(
            height: 250,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.touchedSection == null) {
                        _touchedPieIndex = -1;
                        return;
                      }
                      _touchedPieIndex = response
                          .touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
                sectionsSpace: 3,
                centerSpaceRadius: 60,
                sections: entries.asMap().entries.map((e) {
                  final isTouched = e.key == _touchedPieIndex;
                  final pct = e.value.value / total * 100;
                  return PieChartSectionData(
                    color: colors[e.key % colors.length],
                    value: e.value.value,
                    title: isTouched
                        ? '${pct.toStringAsFixed(1)}%'
                        : '',
                    radius: isTouched ? 65 : 55,
                    titleStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ).animate().scale(
                  begin: const Offset(0.8, 0.8),
                  duration: 600.ms,
                  curve: Curves.elasticOut,
                ),
          ),

          const SizedBox(height: 24),

          // Legend
          ...entries.asMap().entries.map((e) {
            final pct = e.value.value / total * 100;
            final color = colors[e.key % colors.length];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(e.value.key,
                        style: theme.textTheme.bodyMedium),
                  ),
                  Text(
                    '${settings.currencySymbol}${e.value.value.toStringAsFixed(0)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${pct.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── Bar Chart ───────────────────────────────────────────────────────────────
  Widget _buildBarChart(
    BuildContext context,
    ThemeData theme,
    SettingsProvider settings,
  ) {
    if (_monthlyData.isEmpty) {
      return _buildEmptyChart(theme, 'No data available');
    }

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final maxVal = _monthlyData.fold(0.0, (max, d) {
      final income = (d['income'] as num).toDouble();
      final expenses = (d['expenses'] as num).toDouble();
      return [max, income, expenses].reduce((a, b) => a > b ? a : b);
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Income vs Expenses (6 months)',
              style: theme.textTheme.titleLarge),
          const SizedBox(height: 24),
          SizedBox(
            height: 280,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxVal * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor:
                        theme.colorScheme.surface.withOpacity(0.9),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final d = _monthlyData[group.x];
                      final label =
                          rodIndex == 0 ? 'Income' : 'Expenses';
                      final amount = rodIndex == 0
                          ? (d['income'] as num).toDouble()
                          : (d['expenses'] as num).toDouble();
                      return BarTooltipItem(
                        '$label\n${settings.currencySymbol}${amount.toStringAsFixed(0)}',
                        TextStyle(
                          color: rodIndex == 0
                              ? AppTheme.incomeColor
                              : AppTheme.expenseColor,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= _monthlyData.length) {
                          return const SizedBox.shrink();
                        }
                        final m = _monthlyData[idx]['month'] as int;
                        return Text(
                          months[m - 1],
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      getTitlesWidget: (value, meta) => Text(
                        '${settings.currencySymbol}${(value / 1000).toStringAsFixed(0)}k',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: theme.colorScheme.onBackground.withOpacity(0.08),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: _monthlyData.asMap().entries.map((e) {
                  final income = (e.value['income'] as num).toDouble();
                  final exp =
                      (e.value['expenses'] as num).toDouble();
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: income,
                        color: AppTheme.incomeColor,
                        width: 12,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)),
                      ),
                      BarChartRodData(
                        toY: exp,
                        color: AppTheme.expenseColor,
                        width: 12,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ).animate().fadeIn(duration: 500.ms),
          ),
          const SizedBox(height: 16),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendItem(
                  color: AppTheme.incomeColor, label: 'Income'),
              const SizedBox(width: 24),
              _LegendItem(
                  color: AppTheme.expenseColor, label: 'Expenses'),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Line Chart ──────────────────────────────────────────────────────────────
  Widget _buildLineChart(
    BuildContext context,
    ExpenseProvider expenses,
    ThemeData theme,
    SettingsProvider settings,
  ) {
    final dailyData = expenses.getDailyExpenses();
    if (dailyData.isEmpty) {
      return _buildEmptyChart(theme, 'No spending data this month');
    }

    final sortedDays = dailyData.keys.toList()..sort();
    final maxVal =
        dailyData.values.fold(0.0, (a, b) => a > b ? a : b);

    // Running total for cumulative line
    double running = 0;
    final cumulativeSpots = <FlSpot>[];
    final dailySpots = <FlSpot>[];

    for (final day in sortedDays) {
      running += dailyData[day]!;
      cumulativeSpots
          .add(FlSpot(day.toDouble(), running));
      dailySpots
          .add(FlSpot(day.toDouble(), dailyData[day]!));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily Spending Trend (This Month)',
              style: theme.textTheme.titleLarge),
          const SizedBox(height: 24),
          SizedBox(
            height: 280,
            child: LineChart(
              LineChartData(
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBgColor:
                        theme.colorScheme.surface.withOpacity(0.9),
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 5,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      getTitlesWidget: (value, meta) => Text(
                        '${settings.currencySymbol}${(value / 1000).toStringAsFixed(0)}k',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (v) => FlLine(
                    color: theme.colorScheme.onBackground.withOpacity(0.08),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  // Daily spending
                  LineChartBarData(
                    spots: dailySpots,
                    isCurved: true,
                    color: AppTheme.expenseColor,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.expenseColor.withOpacity(0.08),
                    ),
                  ),
                  // Cumulative
                  LineChartBarData(
                    spots: cumulativeSpots,
                    isCurved: true,
                    color: AppTheme.primaryColor,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.primaryColor.withOpacity(0.06),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 500.ms),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendItem(
                  color: AppTheme.expenseColor, label: 'Daily'),
              const SizedBox(width: 24),
              _LegendItem(
                  color: AppTheme.primaryColor,
                  label: 'Cumulative'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChart(ThemeData theme, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📊', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(message, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
