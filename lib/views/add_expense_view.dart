// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../controllers/expense_controller.dart';
// import '../models/expense.dart';
//
// class AddExpenseView extends StatefulWidget {
//   const AddExpenseView({super.key});
//
//   @override
//   State<AddExpenseView> createState() => _AddExpenseViewState();
// }
//
// class _AddExpenseViewState extends State<AddExpenseView> {
//   final _title = TextEditingController();
//   final _amount = TextEditingController();
//
//   String _category = "Food";
//
//   // ✅ Make it mutable (so we can add new categories)
//   final List<String> categories = ["Food", "Travel", "Shopping", "Bills", "Other"];
//
//   @override
//   void dispose() {
//     _title.dispose();
//     _amount.dispose();
//     super.dispose();
//   }
//
//   // ✅ Dialog to add custom category when user selects "Other"
//   Future<void> _addCustomCategory() async {
//     final controller = TextEditingController();
//
//     final result = await showDialog<String>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: const Text("Add Category"),
//         content: TextField(
//           controller: controller,
//           autofocus: true,
//           decoration: const InputDecoration(
//             hintText: "Enter category name (e.g., Gym)",
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx),
//             child: const Text("Cancel"),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               final text = controller.text.trim();
//               if (text.isEmpty) return;
//               Navigator.pop(ctx, text);
//             },
//             child: const Text("Add"),
//           ),
//         ],
//       ),
//     );
//
//     if (result == null) return;
//
//     final newCat = result.trim();
//     if (newCat.isEmpty) return;
//
//     // ✅ Add new category in dropdown list (before "Other")
//     if (!categories.contains(newCat)) {
//       setState(() {
//         categories.insert(categories.length - 1, newCat);
//       });
//     }
//
//     // ✅ Auto-select the newly added category
//     setState(() {
//       _category = newCat;
//     });
//   }
//
//   void _save() async {
//     final title = _title.text.trim();
//     final amount = double.tryParse(_amount.text.trim());
//
//     if (title.isEmpty || amount == null || amount <= 0) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Enter valid title and amount")),
//       );
//       return;
//     }
//
//     final expense = Expense(
//       title: title,
//       amount: amount,
//       category: _category,
//       date: DateTime.now(),
//     );
//
//     await context.read<ExpenseController>().addExpense(expense);
//
//     if (mounted) Navigator.pop(context);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Add Expense")),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             TextField(
//               controller: _title,
//               decoration: const InputDecoration(labelText: "Title"),
//             ),
//             TextField(
//               controller: _amount,
//               keyboardType: TextInputType.number,
//               decoration: const InputDecoration(labelText: "Amount"),
//             ),
//             const SizedBox(height: 12),
//
//             DropdownButtonFormField<String>(
//               value: categories.contains(_category) ? _category : "Food",
//               items: categories
//                   .map((c) => DropdownMenuItem(value: c, child: Text(c)))
//                   .toList(),
//               onChanged: (v) async {
//                 if (v == null) return;
//
//                 if (v == "Other") {
//                   await _addCustomCategory();
//                   return;
//                 }
//
//                 setState(() => _category = v);
//               },
//               decoration: const InputDecoration(labelText: "Category"),
//             ),
//
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: _save,
//               child: const Text("Save"),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }



import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/expense.dart';

class AddExpenseView extends StatefulWidget {
  const AddExpenseView({super.key, this.existingExpense});

  final Expense? existingExpense;

  @override
  State<AddExpenseView> createState() => _AddExpenseViewState();
}

class _AddExpenseViewState extends State<AddExpenseView> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  String _category = "Food";
  DateTime _selectedDate = DateTime.now();

  bool get _isEditMode => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingExpense;
    if (e != null) {
      _title.text = e.title;
      _amount.text = e.amount.toStringAsFixed(2);
      _notes.text = e.notes ?? '';
      _category = categoryIcons.containsKey(e.category) ? e.category : "Other";
      _selectedDate = e.date;
      if (!categoryIcons.containsKey(e.category)) {
        categoryIcons[e.category] = Icons.category;
      }
    }
  }

  // Category icons mapping
  final Map<String, IconData> categoryIcons = {
    "Food": Icons.restaurant,
    "Travel": Icons.flight,
    "Shopping": Icons.shopping_bag,
    "Bills": Icons.receipt_long,
    "Entertainment": Icons.movie,
    "Health": Icons.local_hospital,
    "Education": Icons.school,
    "Other": Icons.more_horiz,
  };

  List<String> get categories => categoryIcons.keys.toList();

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addCustomCategory() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.add_circle_outline,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    "Add Category",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: "e.g., Gym, Pet Care, etc.",
                  prefixIcon: const Icon(Icons.label_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () {
                      final text = controller.text.trim();
                      if (text.isNotEmpty) Navigator.pop(ctx, text);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text("Add"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (result == null || result.isEmpty) return;

    final newCat = result.trim();
    if (!categoryIcons.containsKey(newCat)) {
      setState(() {
        categoryIcons[newCat] = Icons.category;
      });
    }

    setState(() => _category = newCat);
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) return;

    final expense = Expense(
      id: widget.existingExpense?.id,
      title: _title.text.trim(),
      amount: amount,
      category: _category,
      date: _selectedDate,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );

    final c = context.read<ExpenseController>();
    if (_isEditMode) {
      await c.updateExpense(expense);
    } else {
      await c.addExpense(expense);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Text(_isEditMode
                  ? "Expense updated!"
                  : "Expense added successfully!"),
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
        title: Text(_isEditMode ? "Edit Expense" : "Add Expense"),
        elevation: 0,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header Section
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
                  Icon(
                    _isEditMode ? Icons.edit_note : Icons.add_card,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isEditMode ? "Edit Expense" : "New Expense",
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isEditMode
                        ? "Update the details below"
                        : "Fill in the details below",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Title Field
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: "Title",
                hintText: "e.g., Grocery shopping",
                prefixIcon: const Icon(Icons.title),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
              ),
              validator: (v) =>
              (v == null || v.trim().isEmpty) ? "Title is required" : null,
            ),

            const SizedBox(height: 16),

            // Amount Field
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return "Amount is required";
                final amount = double.tryParse(v.trim());
                if (amount == null || amount <= 0) {
                  return "Enter a valid amount";
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Notes (optional)
            TextFormField(
              controller: _notes,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: "Notes (optional)",
                hintText: "e.g., Monthly grocery run",
                prefixIcon: const Icon(Icons.note_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
              ),
            ),

            const SizedBox(height: 16),

            // Category Selector
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outline.withOpacity(0.5)),
                borderRadius: BorderRadius.circular(16),
                color: colorScheme.surfaceContainerHighest,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      "Category",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final isSelected = _category == category;
                      final icon = categoryIcons[category]!;

                      return InkWell(
                        onTap: () async {
                          if (category == "Other") {
                            await _addCustomCategory();
                          } else {
                            setState(() => _category = category);
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primaryContainer
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outline.withOpacity(0.3),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                icon,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurface,
                                size: 28,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                category,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isSelected
                                      ? colorScheme.primary
                                      : colorScheme.onSurface,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Date Selector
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
                        Text(
                          "Date",
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}",
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Save Button
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline),
                  const SizedBox(width: 8),
                  Text(
                    _isEditMode ? "Update Expense" : "Save Expense",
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