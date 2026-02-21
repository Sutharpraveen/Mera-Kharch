import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/income.dart';

class AddIncomeView extends StatefulWidget {
  const AddIncomeView({super.key, this.existingIncome});

  final Income? existingIncome;

  @override
  State<AddIncomeView> createState() => _AddIncomeViewState();
}

class _AddIncomeViewState extends State<AddIncomeView> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController(text: 'Salary');
  final _amount = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _category = 'Salary';

  static const incomeCategories = ['Salary', 'Freelance', 'Other'];

  bool get _isEditMode => widget.existingIncome != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingIncome;
    if (e != null) {
      _title.text = e.title;
      _amount.text = e.amount.toStringAsFixed(2);
      _selectedDate = e.date;
      _category = incomeCategories.contains(e.category) ? e.category : 'Other';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) return;

    final income = Income(
      id: widget.existingIncome?.id,
      title: _title.text.trim(),
      amount: amount,
      date: _selectedDate,
      category: _category,
    );
    final c = context.read<ExpenseController>();
    if (_isEditMode) {
      await c.updateIncome(income);
    } else {
      await c.addIncome(income);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Text(_isEditMode ? "Income updated!" : "Income added!"),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = context.watch<SettingsController>();
    final symbol = settings.currencySymbol;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(_isEditMode ? "Edit Income" : "Add Income"),
        elevation: 0,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primaryContainer,
                    colorScheme.primaryContainer.withOpacity(0.6),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.savings, size: 48, color: colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    _isEditMode ? "Edit Income" : "New Income",
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Salary, Freelance, or Other",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _title,
              decoration: InputDecoration(
                labelText: "Source",
                hintText: "e.g., Salary, Freelance",
                prefixIcon: const Icon(Icons.label_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                filled: true,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "Source is required" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Amount",
                hintText: "0.00",
                prefix: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 12),
                  child: Text(
                    symbol,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                filled: true,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return "Amount is required";
                final a = double.tryParse(v.trim());
                if (a == null || a <= 0) return "Enter valid amount";
                return null;
              },
            ),
            const SizedBox(height: 16),
            Text("Category",
                style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: incomeCategories.map((cat) {
                final selected = _category == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _category = cat),
                    selectedColor: colorScheme.primaryContainer,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _selectDate,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: colorScheme.outline.withOpacity(0.5)),
                  borderRadius: BorderRadius.circular(16),
                  color: colorScheme.surfaceContainerHighest,
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, color: colorScheme.primary),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Date",
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Text(
                          "${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}",
                          style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right,
                        color: colorScheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline),
                  const SizedBox(width: 8),
                  Text(
                    _isEditMode ? "Update Income" : "Save Income",
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
