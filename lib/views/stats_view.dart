import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../controllers/settings_controller.dart';

class StatsView extends StatelessWidget {
  const StatsView({super.key, this.drawer});

  final Drawer? drawer;

  static const categoryIcons = {
    "Food": Icons.restaurant,
    "Travel": Icons.flight,
    "Shopping": Icons.shopping_bag,
    "Bills": Icons.receipt_long,
    "Entertainment": Icons.movie,
    "Health": Icons.local_hospital,
    "Education": Icons.school,
    "Other": Icons.more_horiz,
  };

  static const _chartColors = [
    Color(0xFF4CAF50),
    Color(0xFF2196F3),
    Color(0xFFFF9800),
    Color(0xFF9C27B0),
    Color(0xFFE91E63),
    Color(0xFF00BCD4),
    Color(0xFF795548),
    Color(0xFF607D8B),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final c = context.watch<ExpenseController>();
    final settings = context.watch<SettingsController>();
    final symbol = settings.currencySymbol;
    final categoryTotals = c.statsCategoryTotals;
    final monthly = c.statsMonthlyBreakdown;
    final keys = monthly.keys.toList()..sort((a, b) => a.compareTo(b));
    final (rangeStart, rangeEnd) = c.statsDateRange;

    final body = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Date range chips
        Text("Date range",
            style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _rangeChip(context, c, StatsRange.thisMonth, "This month"),
            _rangeChip(context, c, StatsRange.last3Months, "Last 3 months"),
            _rangeChip(context, c, StatsRange.last6Months, "Last 6 months"),
            _rangeChip(context, c, StatsRange.custom, "Custom", onTap: () => _pickCustomRange(context, c)),
          ],
        ),
        if (c.statsRange == StatsRange.custom)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "${DateFormat('dd MMM yyyy').format(rangeStart)} – ${DateFormat('dd MMM yyyy').format(rangeEnd)}",
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 20),
        // Summary cards
        Text("Summary",
            style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Card(
                elevation: 0,
                color: colorScheme.primaryContainer,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Income", style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onPrimaryContainer)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text("$symbol${c.statsIncome.toStringAsFixed(0)}",
                            style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold, color: colorScheme.onPrimaryContainer)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                elevation: 0,
                color: colorScheme.errorContainer,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Expenses", style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onErrorContainer)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text("$symbol${c.statsExpense.toStringAsFixed(0)}",
                            style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold, color: colorScheme.onErrorContainer)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: c.statsBalance >= 0 ? colorScheme.tertiaryContainer : colorScheme.errorContainer.withOpacity(0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Balance", style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurface)),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text("$symbol${c.statsBalance.toStringAsFixed(0)}",
                        style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: c.statsBalance >= 0 ? colorScheme.onTertiaryContainer : colorScheme.error)),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (settings.monthlyBudget > 0 && c.statsRange == StatsRange.thisMonth) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (c.statsExpense / settings.monthlyBudget).clamp(0.0, 1.0),
              minHeight: 12,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                  c.statsExpense > settings.monthlyBudget ? colorScheme.error : colorScheme.primary),
            ),
          ),
          const SizedBox(height: 4),
          Text("${symbol}${c.statsExpense.toStringAsFixed(0)} / ${symbol}${settings.monthlyBudget.toStringAsFixed(0)}",
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
        ],
        const SizedBox(height: 24),
        // Pie chart - By category
        Text("By category", style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (categoryTotals.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text("No expenses in this range", style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant))),
            ),
          )
        else ...[
          SizedBox(
            height: 220,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: _buildPieSections(categoryTotals, colorScheme),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...categoryTotals.entries.toList().asMap().entries.map((entry) {
            final i = entry.key;
            final e = entry.value;
            final total = categoryTotals.values.fold<double>(0, (a, b) => a + b);
            final pct = total > 0 ? (e.value / total) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: _chartColors[i % _chartColors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      e.key,
                      style: theme.textTheme.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text("${(pct * 100).toStringAsFixed(1)}%", style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
                  const SizedBox(width: 8),
                  Text("$symbol${e.value.toStringAsFixed(0)}", style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 24),
        // Bar chart - Monthly
        Text("Monthly trend", style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (keys.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text("No data", style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant))),
            ),
          )
        else
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (monthly.values.fold<double>(0, (a, b) => a > b ? a : b) * 1.2).clamp(1, double.infinity),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.round().clamp(0, keys.length - 1);
                        final key = keys[index];
                        final y = key ~/ 100;
                        final m = key % 100;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(DateFormat('MMM').format(DateTime(y, m)), style: theme.textTheme.bodySmall),
                        );
                      },
                      reservedSize: 32,
                      interval: 1,
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: keys.asMap().entries.map((entry) {
                  final i = entry.key;
                  final k = entry.value;
                  final amt = monthly[k] ?? 0.0;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: amt,
                        color: colorScheme.primary,
                        width: 20,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                    showingTooltipIndicators: [],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
    );

    if (drawer == null) return body;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: drawer,
      appBar: AppBar(title: const Text("Statistics"), centerTitle: true, elevation: 0),
      body: body,
    );
  }

  Widget _rangeChip(BuildContext context, ExpenseController c, StatsRange range, String label, {VoidCallback? onTap}) {
    final theme = Theme.of(context);
    final selected = c.statsRange == range;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        if (range == StatsRange.custom) {
          onTap?.call();
        } else {
          c.setStatsRange(range);
        }
      },
      selectedColor: theme.colorScheme.primaryContainer,
      checkmarkColor: theme.colorScheme.primary,
    );
  }

  Future<void> _pickCustomRange(BuildContext context, ExpenseController c) async {
    final now = DateTime.now();
    final start = await showDatePicker(context: context, initialDate: DateTime(now.year, now.month - 1, 1), firstDate: DateTime(2020), lastDate: now);
    if (start == null || !context.mounted) return;
    final end = await showDatePicker(context: context, initialDate: start.isBefore(now) ? now : start, firstDate: start, lastDate: now);
    if (end == null || !context.mounted) return;
    c.setStatsRange(StatsRange.custom, customStart: start, customEnd: end);
  }

  List<PieChartSectionData> _buildPieSections(Map<String, double> categoryTotals, ColorScheme colorScheme) {
    final total = categoryTotals.values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return [];
    final entries = categoryTotals.entries.toList();
    return entries.asMap().entries.map((entry) {
      final i = entry.key;
      final e = entry.value;
      final value = e.value;
      final pct = (value / total * 100).toStringAsFixed(0);
      return PieChartSectionData(
        color: _chartColors[i % _chartColors.length],
        value: value,
        title: "$pct%",
        radius: 48,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }
}
