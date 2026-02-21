import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/income.dart';
import 'add_income_view.dart';

class IncomeListView extends StatelessWidget {
  const IncomeListView({super.key, this.drawer});

  final Drawer? drawer;

  static const categoryIcons = {
    'Salary': Icons.work,
    'Freelance': Icons.computer,
    'Other': Icons.more_horiz,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final c = context.watch<ExpenseController>();
    final settings = context.watch<SettingsController>();
    final symbol = settings.currencySymbol;
    final list = c.incomes;

    final body = Column(
      children: [
        if (c.loading)
          const LinearProgressIndicator()
        else
          const SizedBox.shrink(),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.savings_outlined,
                          size: 64, color: colorScheme.primary.withOpacity(0.5)),
                      const SizedBox(height: 16),
                      Text("No income entries",
                          style: theme.textTheme.titleMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AddIncomeView()),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text("Add Income"),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final i = list[index];
                    final icon = categoryIcons[i.category] ?? Icons.savings;
                    return Dismissible(
                      key: ValueKey(i.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete_outline,
                            color: Colors.white, size: 28),
                      ),
                      confirmDismiss: (dir) async {
                        return await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text("Delete income?"),
                            content: const Text(
                                "This action cannot be undone."),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text("Cancel")),
                              FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: FilledButton.styleFrom(
                                      backgroundColor: Colors.red),
                                  child: const Text("Delete")),
                            ],
                          ),
                        );
                      },
                      onDismissed: (_) {
                        c.deleteIncome(i.id!);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Income deleted")));
                      },
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AddIncomeView(existingIncome: i),
                            ),
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, color: colorScheme.primary),
                          ),
                          title: Text(
                            i.title,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          subtitle: Text(
                            "${i.category} • ${DateFormat('dd MMM yyyy').format(i.date)}",
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant),
                          ),
                          trailing: Text(
                            "$symbol${i.amount.toStringAsFixed(2)}",
                            style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );

    if (drawer == null) return body;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: drawer,
      appBar: AppBar(
        title: const Text("Income"),
        centerTitle: true,
        elevation: 0,
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_income',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddIncomeView()),
        ),
        icon: const Icon(Icons.add),
        label: const Text("Add Income"),
      ),
    );
  }
}
