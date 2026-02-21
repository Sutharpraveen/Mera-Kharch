import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../models/recurring_expense.dart';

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

class AddRecurringView extends StatefulWidget {
  const AddRecurringView({super.key, this.existing});

  final RecurringExpense? existing;

  @override
  State<AddRecurringView> createState() => _AddRecurringViewState();
}

class _AddRecurringViewState extends State<AddRecurringView> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  String _category = "Bills";
  String _repeatType = "monthly";
  int _dayOfMonth = 1;
  DateTime _startDate = DateTime.now();

  bool get _isEditMode => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    if (r != null) {
      _title.text = r.title;
      _amount.text = r.amount.toStringAsFixed(2);
      _notes.text = r.notes ?? '';
      _category = _categoryIcons.containsKey(r.category) ? r.category : "Other";
      _repeatType = r.repeatType;
      _dayOfMonth = r.dayOfMonth.clamp(1, 31);
      _startDate = r.startDate;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _title.text.trim();
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) return;

    final r = RecurringExpense(
      id: widget.existing?.id,
      title: title,
      amount: amount,
      category: _category,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      repeatType: _repeatType,
      startDate: _startDate,
      dayOfMonth: _dayOfMonth,
      lastAppliedDate: widget.existing?.lastAppliedDate,
    );

    final c = context.read<ExpenseController>();
    if (_isEditMode) {
      await c.updateRecurringExpense(r);
    } else {
      await c.addRecurringExpense(r);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode ? "Recurring updated" : "Recurring added"),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(_isEditMode ? "Edit recurring" : "Add recurring"),
        elevation: 0,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _title,
              decoration: InputDecoration(
                labelText: "Title",
                hintText: "e.g. Rent, Netflix",
                prefixIcon: const Icon(Icons.title),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              validator: (v) =>
                  v?.trim().isEmpty ?? true ? "Enter title" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Amount",
                prefixIcon: const Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                if (n == null || n <= 0) return "Enter valid amount";
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(
                labelText: "Category",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              items: _categoryIcons.keys
                  .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? "Other"),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(
                labelText: "Notes (optional)",
                prefixIcon: const Icon(Icons.notes),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            Text(
              "Repeat",
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: "monthly", label: Text("Monthly")),
                ButtonSegment(value: "weekly", label: Text("Weekly")),
              ],
              selected: {_repeatType},
              onSelectionChanged: (s) =>
                  setState(() => _repeatType = s.first),
            ),
            if (_repeatType == 'monthly') ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _dayOfMonth.clamp(1, 31),
                decoration: InputDecoration(
                  labelText: "Day of month",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
                items: List.generate(31, (i) => i + 1)
                    .map((d) =>
                        DropdownMenuItem(value: d, child: Text("$d")))
                    .toList(),
                onChanged: (v) => setState(() => _dayOfMonth = v ?? 1),
              ),
            ],
            const SizedBox(height: 16),
            ListTile(
              title: const Text("Start date"),
              subtitle: Text(
                "${_startDate.day}/${_startDate.month}/${_startDate.year}",
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: const Icon(Icons.calendar_today),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colorScheme.outline.withOpacity(0.3)),
              ),
              onTap: _pickStartDate,
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(_isEditMode ? "Update" : "Add recurring"),
            ),
          ],
        ),
      ),
    );
  }
}
