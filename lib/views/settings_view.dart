import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/expense_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/expense.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, this.drawer});

  final Drawer? drawer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final expenseCtrl = context.watch<ExpenseController>();
    final settingsCtrl = context.watch<SettingsController>();
    final themeCtrl = context.watch<ThemeController>();

    final body = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text("Budget & currency",
            style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Monthly budget",
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                _BudgetField(
                  initialBudget: settingsCtrl.monthlyBudget,
                  currencySymbol: settingsCtrl.currencySymbol,
                  onSaved: (n) => settingsCtrl.setMonthlyBudget(n),
                ),
                if (settingsCtrl.monthlyBudget > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      "Current: ${settingsCtrl.currencySymbol}${settingsCtrl.monthlyBudget.toStringAsFixed(0)}",
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Currency",
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: SettingsController.currencies
                      .map((c) => ChoiceChip(
                            label: Text(c['name']!),
                            selected:
                                settingsCtrl.currencySymbol == c['symbol'],
                            onSelected: (_) =>
                                settingsCtrl.setCurrency(c['symbol']!),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text("Theme",
            style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.light_mode),
                title: const Text("Light"),
                selected: themeCtrl.themeMode == ThemeMode.light,
                trailing: themeCtrl.themeMode == ThemeMode.light
                    ? Icon(Icons.check_circle, color: colorScheme.primary)
                    : null,
                onTap: () => themeCtrl.setThemeMode(ThemeMode.light),
              ),
              ListTile(
                leading: const Icon(Icons.dark_mode),
                title: const Text("Dark"),
                selected: themeCtrl.themeMode == ThemeMode.dark,
                trailing: themeCtrl.themeMode == ThemeMode.dark
                    ? Icon(Icons.check_circle, color: colorScheme.primary)
                    : null,
                onTap: () => themeCtrl.setThemeMode(ThemeMode.dark),
              ),
              ListTile(
                leading: const Icon(Icons.brightness_4),
                title: const Text("System"),
                selected: themeCtrl.themeMode == ThemeMode.system,
                trailing: themeCtrl.themeMode == ThemeMode.system
                    ? Icon(Icons.check_circle, color: colorScheme.primary)
                    : null,
                onTap: () => themeCtrl.setThemeMode(ThemeMode.system),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text("Data",
            style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outline.withOpacity(0.3))),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.backup),
                title: const Text("Backup data"),
                subtitle: const Text("Save all data as JSON file"),
                onTap: () => _backupData(context, expenseCtrl, settingsCtrl),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text("Restore from backup"),
                subtitle: const Text("Load from a backup JSON file"),
                onTap: () => _restoreData(context, expenseCtrl, settingsCtrl),
              ),
              ListTile(
                leading: const Icon(Icons.upload_file),
                title: const Text("Export to CSV"),
                onTap: () => _exportCsv(context, expenseCtrl, settingsCtrl),
              ),
              ListTile(
                leading: Icon(Icons.delete_forever, color: colorScheme.error),
                title: Text("Clear all data",
                    style: TextStyle(color: colorScheme.error)),
                onTap: () => _confirmClearData(context, expenseCtrl),
              ),
            ],
          ),
        ),
      ],
    );

    if (drawer == null) return body;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: drawer,
      appBar: AppBar(
        title: const Text("Settings"),
        centerTitle: true,
        elevation: 0,
      ),
      body: body,
    );
  }

  Future<void> _backupData(
    BuildContext context,
    ExpenseController expenseCtrl,
    SettingsController settingsCtrl,
  ) async {
    final json = expenseCtrl.exportBackup(
      settingsCtrl.currencySymbol,
      settingsCtrl.monthlyBudget,
    );
    try {
      final dir = await getTemporaryDirectory();
      final name = 'mera_kharach_backup_${DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first}.json';
      final file = File('${dir.path}/$name');
      await file.writeAsString(json);
      await Share.shareXFiles([XFile(file.path)], text: 'Mera Kharach backup');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup file ready to save')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    }
  }

  Future<void> _restoreData(
    BuildContext context,
    ExpenseController expenseCtrl,
    SettingsController settingsCtrl,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return;
    final path = result.files.single.path!;
    String content;
    try {
      content = await File(path).readAsString();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read file: $e')),
        );
      }
      return;
    }
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from backup?'),
        content: const Text(
          'This will replace all current expenses and income with the backup. Current data will be lost. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final error = await expenseCtrl.restoreBackup(content, settingsCtrl);
    if (context.mounted) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $error')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data restored successfully')),
        );
      }
    }
  }

  Future<void> _exportCsv(
      BuildContext context,
      ExpenseController expenseCtrl,
      SettingsController settingsCtrl) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Export to CSV"),
        content: const Text("Export all expenses or choose a date range?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, "cancel"),
              child: const Text("Cancel")),
          TextButton(
              onPressed: () => Navigator.pop(ctx, "all"),
              child: const Text("Export all")),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, "range"),
              child: const Text("Date range")),
        ],
      ),
    );
    if (choice == null || choice == "cancel" || !context.mounted) return;

    List<Expense> rows;
    if (choice == "all") {
      rows = expenseCtrl.expenses;
    } else {
      final now = DateTime.now();
      final start = await showDatePicker(
        context: context,
        initialDate: DateTime(now.year, now.month - 1, 1),
        firstDate: DateTime(2020),
        lastDate: now,
      );
      if (start == null || !context.mounted) return;
      final end = await showDatePicker(
        context: context,
        initialDate: start.isBefore(now) ? now : start,
        firstDate: start,
        lastDate: now,
      );
      if (end == null || !context.mounted) return;
      rows = expenseCtrl.getExpensesBetween(start, end);
    }

    if (rows.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("No expenses to export in this range")));
      }
      return;
    }
    final sb = StringBuffer();
    sb.writeln("Date,Title,Category,Amount,Notes");
    for (final e in rows) {
      sb.writeln(
        "${e.date.toIso8601String()},${e.title},${e.category},${e.amount},${e.notes ?? ''}",
      );
    }
    final csv = sb.toString();
    await Share.share(
      csv,
      subject: "Expense export",
      sharePositionOrigin: Rect.fromLTWH(0, 0, 100, 100),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Export shared")));
    }
  }

  Future<void> _confirmClearData(
      BuildContext context, ExpenseController expenseCtrl) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Clear all data?"),
        content: const Text(
            "This will delete all expenses and income. This cannot be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel")),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Delete all")),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await expenseCtrl.clearAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("All data cleared")));
      }
    }
  }
}

class _BudgetField extends StatefulWidget {
  const _BudgetField({
    required this.initialBudget,
    required this.currencySymbol,
    required this.onSaved,
  });

  final double initialBudget;
  final String currencySymbol;
  final ValueChanged<double> onSaved;

  @override
  State<_BudgetField> createState() => _BudgetFieldState();
}

class _BudgetFieldState extends State<_BudgetField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialBudget > 0
          ? widget.initialBudget.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void didUpdateWidget(_BudgetField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialBudget != widget.initialBudget) {
      _controller.text = widget.initialBudget > 0
          ? widget.initialBudget.toStringAsFixed(0)
          : '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        hintText: "e.g. 25000",
        prefixText: "${widget.currencySymbol} ",
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
      onSubmitted: (v) {
        final n = double.tryParse(v.trim());
        if (n != null && n >= 0) widget.onSaved(n);
      },
    );
  }
}
