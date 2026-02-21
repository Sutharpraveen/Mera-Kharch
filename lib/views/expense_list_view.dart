import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../controllers/theme_controller.dart';
import '../controllers/settings_controller.dart';
import 'add_expense_view.dart';

class ExpenseListView extends StatelessWidget {
  const ExpenseListView({super.key, this.drawer});

  final Drawer? drawer;

  final Map<String, IconData> categoryIcons = const {
    "Food": Icons.restaurant,
    "Travel": Icons.flight,
    "Shopping": Icons.shopping_bag,
    "Bills": Icons.receipt_long,
    "Entertainment": Icons.movie,
    "Health": Icons.local_hospital,
    "Education": Icons.school,
    "Other": Icons.more_horiz,
  };

  Future<void> _pickDate(BuildContext context) async {
    final c = context.read<ExpenseController>();
    final picked = await showDatePicker(
      context: context,
      initialDate: c.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) c.setSelectedDate(picked);
  }

  String _filterLabel(ExpenseController c) {
    switch (c.dateFilterMode) {
      case DateFilterMode.all:
        return 'All time';
      case DateFilterMode.day:
        return DateFormat('dd MMM yyyy').format(c.selectedDate);
      case DateFilterMode.week:
        final start = c.selectedDate
            .subtract(Duration(days: c.selectedDate.weekday - 1));
        final end = start.add(const Duration(days: 6));
        return '${DateFormat('dd MMM').format(start)} – ${DateFormat('dd MMM').format(end)}';
      case DateFilterMode.month:
        return DateFormat('MMMM yyyy').format(c.selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ExpenseController>();
    final themeCtrl = context.watch<ThemeController>();
    final list = c.filteredExpenses;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = c.filteredTotal;

    final settings = context.watch<SettingsController>();
    final symbol = settings.currencySymbol;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: drawer,
      appBar: AppBar(
        title: const Text("Mera Kharach"),
        centerTitle: true,
        elevation: 0,
        actions: [
          PopupMenuButton<SortBy>(
            icon: const Icon(Icons.sort),
            tooltip: "Sort",
            onSelected: (v) => c.setSortBy(v),
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: SortBy.dateDesc, child: Text("Date (newest)")),
              const PopupMenuItem(
                  value: SortBy.dateAsc, child: Text("Date (oldest)")),
              const PopupMenuItem(
                  value: SortBy.amountHigh, child: Text("Amount (high)")),
              const PopupMenuItem(
                  value: SortBy.amountLow, child: Text("Amount (low)")),
              const PopupMenuItem(
                  value: SortBy.category, child: Text("Category")),
            ],
          ),
          IconButton(
            onPressed: () => _pickDate(context),
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: "Select Date",
          ),
          PopupMenuButton<ThemeMode>(
            icon: Icon(themeCtrl.themeMode == ThemeMode.dark
                ? Icons.dark_mode
                : themeCtrl.themeMode == ThemeMode.light
                    ? Icons.light_mode
                    : Icons.brightness_4),
            tooltip: "Theme",
            onSelected: (v) => themeCtrl.setThemeMode(v),
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: ThemeMode.light, child: Text("Light")),
              const PopupMenuItem(value: ThemeMode.dark, child: Text("Dark")),
              const PopupMenuItem(
                  value: ThemeMode.system, child: Text("System")),
            ],
          ),
        ],
      ),
      body: c.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _SearchBar(controller: c),
                ),
                // Date range chips
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(context, c, DateFilterMode.all, "All"),
                      _chip(context, c, DateFilterMode.day, "Today"),
                      _chip(context, c, DateFilterMode.week, "Week"),
                      _chip(context, c, DateFilterMode.month, "Month"),
                    ],
                  ),
                ),
                // Category filter
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      _categoryChip(context, c, null, "All"),
                      ...categoryIcons.keys.map((k) =>
                          _categoryChip(context, c, k, k)),
                    ],
                  ),
                ),
                // Date & Total Card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.primaryContainer,
                        colorScheme.secondaryContainer,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.dateFilterMode == DateFilterMode.all
                                    ? "Date range"
                                    : c.dateFilterMode == DateFilterMode.day
                                        ? "Selected Date"
                                        : c.dateFilterMode == DateFilterMode.week
                                            ? "This Week"
                                            : "This Month",
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onPrimaryContainer
                                        .withOpacity(0.7)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _filterLabel(c),
                                style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onPrimaryContainer),
                              ),
                            ],
                          ),
                          FilledButton.tonal(
                            onPressed: () => _pickDate(context),
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.edit_calendar, size: 18),
                                SizedBox(width: 6),
                                Text("Change"),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Filtered Total",
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onPrimaryContainer
                                        .withOpacity(0.7)),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "$symbol${total.toStringAsFixed(2)}",
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.primary),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "${list.length} items",
                              style: theme.textTheme.titleMedium?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // This month + balance
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: colorScheme.outline.withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("This month",
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant)),
                          Text(
                            "$symbol${c.thisMonthTotal.toStringAsFixed(2)} (${c.thisMonthCount})",
                            style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      if (c.thisMonthIncome > 0 || c.thisMonthTotal > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Balance (Income − Expense)",
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant)),
                            Text(
                              "$symbol${c.thisMonthBalance.toStringAsFixed(2)}",
                              style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: c.thisMonthBalance >= 0
                                      ? colorScheme.primary
                                      : colorScheme.error),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (settings.monthlyBudget > 0) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                "Budget ${symbol}${c.thisMonthTotal.toStringAsFixed(0)} / ${symbol}${settings.monthlyBudget.toStringAsFixed(0)}",
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "Remaining ${symbol}${(settings.monthlyBudget - c.thisMonthTotal).toStringAsFixed(0)}",
                              style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: (settings.monthlyBudget - c.thisMonthTotal) >= 0
                                      ? colorScheme.primary
                                      : colorScheme.error),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (c.thisMonthTotal / settings.monthlyBudget)
                                .clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              c.thisMonthTotal > settings.monthlyBudget
                                  ? colorScheme.error
                                  : colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                // Expense List
                Expanded(
                  child: list.isEmpty
                      ? _buildEmptyState(context)
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final e = list[index];
                            final icon =
                                categoryIcons[e.category] ?? Icons.category;
                            return Dismissible(
                              key: ValueKey(e.id ?? 'expense_${e.hashCode}'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.centerRight,
                                child: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              confirmDismiss: (direction) async {
                                return await showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20)),
                                    title: const Text("Delete Expense?"),
                                    content: const Text(
                                        "This action cannot be undone."),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text("Cancel"),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        style: FilledButton.styleFrom(
                                            backgroundColor: Colors.red),
                                        child: const Text("Delete"),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              onDismissed: (direction) {
                                c.deleteExpense(e.id!);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Row(
                                      children: [
                                        Icon(Icons.check_circle,
                                            color: Colors.white),
                                        SizedBox(width: 12),
                                        Text("Expense deleted"),
                                      ],
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: colorScheme.outline
                                          .withOpacity(0.2)),
                                ),
                                child: ListTile(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AddExpenseView(
                                          existingExpense: e),
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  leading: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(icon,
                                        color: colorScheme.primary, size: 24),
                                  ),
                                  title: Text(
                                    e.title,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      children: [
                                        Icon(Icons.label_outline,
                                            size: 14,
                                            color: colorScheme
                                                .onSurfaceVariant),
                                        const SizedBox(width: 4),
                                        Text(
                                          e.category,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "$symbol${e.amount.toStringAsFixed(2)}",
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: colorScheme.primary),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        DateFormat('h:mm a').format(e.date),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_expense',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddExpenseView()),
        ),
        icon: const Icon(Icons.add),
        label: const Text("Add Expense"),
      ),
    );
  }

  Widget _chip(
      BuildContext context, ExpenseController c, DateFilterMode mode, String label) {
    final theme = Theme.of(context);
    final selected = c.dateFilterMode == mode;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        c.setDateFilterMode(mode);
        c.setSelectedDate(DateTime.now());
      },
      selectedColor: theme.colorScheme.primaryContainer,
      checkmarkColor: theme.colorScheme.primary,
    );
  }

  Widget _categoryChip(
      BuildContext context, ExpenseController c, String? category, String label) {
    final theme = Theme.of(context);
    final selected = c.selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => c.setSelectedCategory(category),
        selectedColor: theme.colorScheme.primaryContainer,
        checkmarkColor: theme.colorScheme.primary,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 80,
                color: colorScheme.primary.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "No Expenses Yet",
              style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold, color: colorScheme.onSurface),
            ),
            const SizedBox(height: 12),
            Text(
              "Start tracking your expenses by\nadding your first transaction",
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddExpenseView()),
              ),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text("Add Your First Expense"),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar({required this.controller});

  final ExpenseController controller;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _tc;

  @override
  void initState() {
    super.initState();
    _tc = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _tc,
      onChanged: (v) => widget.controller.setSearchQuery(v),
      decoration: InputDecoration(
        hintText: "Search by title...",
        prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        isDense: true,
      ),
    );
  }
}
