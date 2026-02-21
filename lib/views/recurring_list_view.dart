import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/recurring_expense.dart';
import 'add_recurring_view.dart';

const Map<String, IconData> _categoryIcons = {
  "Food": Icons.restaurant,
  "Travel": Icons.flight,
  "Shopping": Icons.shopping_bag,
  "Bills": Icons.receipt_long,
  "Entertainment": Icons.movie,
  "Health": Icons.local_hospital,
  "Education": Icons.school,
  "Other": Icons.more_horiz,
};

class RecurringListView extends StatelessWidget {
  const RecurringListView({super.key, this.drawer});

  final Drawer? drawer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final c = context.watch<ExpenseController>();
    final settings = context.watch<SettingsController>();
    final symbol = settings.currencySymbol;
    final list = c.recurringExpenses;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: drawer,
      appBar: AppBar(
        title: const Text("Recurring"),
        centerTitle: true,
        elevation: 0,
      ),
      body: list.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.repeat,
                    size: 64,
                    color: colorScheme.outline,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No recurring expenses",
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Add rent, subscriptions, etc.\nThey'll be added automatically each month or week.",
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _openAdd(context),
                    icon: const Icon(Icons.add),
                    label: const Text("Add recurring"),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final r = list[index];
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(
                        _categoryIcons[r.category] ?? Icons.repeat,
                        color: colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      r.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    subtitle: Text(
                      "${r.repeatType == 'monthly' ? 'Monthly' : 'Weekly'} • ${r.category}${r.repeatType == 'monthly' ? ' • Day ${r.dayOfMonth}' : ''}",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            "$symbol${r.amount.toStringAsFixed(0)}",
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _openEdit(context, r);
                            if (v == 'delete') _confirmDelete(context, c, r);
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined),
                                  SizedBox(width: 8),
                                  Text("Edit"),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline),
                                  SizedBox(width: 8),
                                  Text("Delete"),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    onTap: () => _openEdit(context, r),
                  ),
                );
              },
            ),
      floatingActionButton: list.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _openAdd(context),
              icon: const Icon(Icons.add),
              label: const Text("Add recurring"),
            )
          : null,
    );
  }

  void _openAdd(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddRecurringView(),
      ),
    );
  }

  void _openEdit(BuildContext context, RecurringExpense r) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddRecurringView(existing: r),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpenseController c,
    RecurringExpense r,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete recurring?"),
        content: Text(
          "This will stop \"${r.title}\" from being added in the future. Already added expenses will remain.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (ok == true && r.id != null && context.mounted) {
      await c.deleteRecurringExpense(r.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Recurring expense removed")),
        );
      }
    }
  }
}
