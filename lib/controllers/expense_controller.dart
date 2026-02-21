import 'dart:convert';

import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../models/recurring_expense.dart';
import '../services/db_service.dart';
import 'settings_controller.dart';

enum DateFilterMode { all, day, week, month }

enum SortBy { dateDesc, dateAsc, amountHigh, amountLow, category }

enum StatsRange { thisMonth, last3Months, last6Months, custom }

class ExpenseController extends ChangeNotifier {
  final DbService _db = DbService();

  List<Expense> expenses = [];
  List<Income> incomes = [];
  List<RecurringExpense> recurringExpenses = [];
  bool loading = false;

  DateTime selectedDate = DateTime.now();
  DateFilterMode dateFilterMode = DateFilterMode.day;
  String searchQuery = '';
  SortBy sortBy = SortBy.dateDesc;
  String? selectedCategory;

  StatsRange statsRange = StatsRange.thisMonth;
  DateTime? statsCustomStart;
  DateTime? statsCustomEnd;

  Future<void> loadExpenses() async {
    loading = true;
    notifyListeners();
    try {
      expenses = await _db.getExpenses();
      incomes = await _db.getIncome();
      await _applyRecurringExpenses();
      expenses = await _db.getExpenses();
      recurringExpenses = await _db.getRecurringExpenses();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Create expense entries for any due recurring expenses and update lastAppliedDate.
  /// Uses a single DB transaction so a crash cannot leave duplicate expenses without updating lastAppliedDate.
  Future<void> _applyRecurringExpenses() async {
    final list = await _db.getRecurringExpenses();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final expensesToInsert = <Expense>[];
    final recurringToUpdate = <RecurringExpense>[];

    for (final r in list) {
      DateTime? lastApplied = r.lastAppliedDate;

      if (r.repeatType == 'monthly') {
        DateTime next = lastApplied != null
            ? _nextMonthDate(lastApplied, r.dayOfMonth)
            : _monthDate(r.startDate.year, r.startDate.month, r.dayOfMonth);
        while (!next.isAfter(today)) {
          expensesToInsert.add(Expense(
            id: null,
            title: r.title,
            amount: r.amount,
            category: r.category,
            date: next,
            notes: r.notes,
          ));
          lastApplied = next;
          next = _nextMonthDate(next, r.dayOfMonth);
        }
        if (lastApplied != null && lastApplied != r.lastAppliedDate) {
          recurringToUpdate.add(r.copyWith(lastAppliedDate: lastApplied));
        }
      } else if (r.repeatType == 'weekly') {
        DateTime next = lastApplied != null
            ? DateTime(lastApplied.year, lastApplied.month, lastApplied.day)
            : DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
        if (next.isBefore(DateTime(r.startDate.year, r.startDate.month, r.startDate.day))) {
          next = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
        }
        while (!next.isAfter(today)) {
          expensesToInsert.add(Expense(
            id: null,
            title: r.title,
            amount: r.amount,
            category: r.category,
            date: next,
            notes: r.notes,
          ));
          lastApplied = next;
          next = next.add(const Duration(days: 7));
        }
        if (lastApplied != null && lastApplied != r.lastAppliedDate) {
          recurringToUpdate.add(r.copyWith(lastAppliedDate: lastApplied));
        }
      }
    }

    if (expensesToInsert.isNotEmpty || recurringToUpdate.isNotEmpty) {
      await _db.applyRecurringInTransaction(expensesToInsert, recurringToUpdate);
    }
  }

  static DateTime _monthDate(int year, int month, int dayOfMonth) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final d = dayOfMonth > lastDay ? lastDay : dayOfMonth;
    return DateTime(year, month, d);
  }

  static DateTime _nextMonthDate(DateTime from, int dayOfMonth) {
    final next = DateTime(from.year, from.month + 1, 1);
    return _monthDate(next.year, next.month, dayOfMonth);
  }

  void setSelectedDate(DateTime date) {
    selectedDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  void setDateFilterMode(DateFilterMode mode) {
    dateFilterMode = mode;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query.trim().toLowerCase();
    notifyListeners();
  }

  void setSortBy(SortBy value) {
    sortBy = value;
    notifyListeners();
  }

  void setSelectedCategory(String? category) {
    selectedCategory = category;
    notifyListeners();
  }

  void setStatsRange(StatsRange range, {DateTime? customStart, DateTime? customEnd}) {
    statsRange = range;
    statsCustomStart = customStart;
    statsCustomEnd = customEnd;
    notifyListeners();
  }

  (DateTime, DateTime) get statsDateRange {
    final now = DateTime.now();
    switch (statsRange) {
      case StatsRange.thisMonth:
        return (DateTime(now.year, now.month, 1), now);
      case StatsRange.last3Months:
        final start = DateTime(now.year, now.month - 2, 1);
        return (start, now);
      case StatsRange.last6Months:
        final start = DateTime(now.year, now.month - 5, 1);
        return (start, now);
      case StatsRange.custom:
        final s = statsCustomStart ?? DateTime(now.year, now.month, 1);
        final e = statsCustomEnd ?? now;
        return (s.isBefore(e) ? s : e, s.isBefore(e) ? e : s);
    }
  }

  bool _inStatsRange(DateTime d, DateTime start, DateTime end) {
    final dLocal = d.isUtc ? d.toLocal() : d;
    final day = DateTime(dLocal.year, dLocal.month, dLocal.day);
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return (day.isAfter(s) || day.isAtSameMomentAs(s)) &&
        (day.isBefore(e) || day.isAtSameMomentAs(e));
  }

  Map<String, double> get categoryTotals {
    final map = <String, double>{};
    for (final e in expenses) {
      if (_isInThisMonth(e.date)) {
        map[e.category] = (map[e.category] ?? 0) + e.amount;
      }
    }
    return map;
  }

  Map<String, double> get statsCategoryTotals {
    final (start, end) = statsDateRange;
    final map = <String, double>{};
    for (final e in expenses) {
      if (_inStatsRange(e.date, start, end)) {
        map[e.category] = (map[e.category] ?? 0) + e.amount;
      }
    }
    return map;
  }

  Map<int, double> get last6MonthsExpenses {
    final now = DateTime.now();
    final map = <int, double>{};
    for (var i = 0; i < 6; i++) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = d.year * 100 + d.month;
      map[key] = expenses
          .where((e) =>
              e.date.year == d.year && e.date.month == d.month)
          .fold<double>(0, (sum, e) => sum + e.amount);
    }
    return map;
  }

  Map<int, double> get statsMonthlyBreakdown {
    final (start, end) = statsDateRange;
    final map = <int, double>{};
    var d = DateTime(start.year, start.month, 1);
    final endMonth = DateTime(end.year, end.month, 1);
    while (!d.isAfter(endMonth)) {
      final key = d.year * 100 + d.month;
      map[key] = expenses
          .where((e) =>
              e.date.year == d.year && e.date.month == d.month)
          .fold<double>(0, (sum, e) => sum + e.amount);
      d = DateTime(d.year, d.month + 1, 1);
    }
    return map;
  }

  double get statsExpense {
    final (start, end) = statsDateRange;
    return expenses
        .where((e) => _inStatsRange(e.date, start, end))
        .fold<double>(0, (sum, e) => sum + e.amount);
  }

  double get statsIncome {
    final (start, end) = statsDateRange;
    return incomes
        .where((e) => _inStatsRange(e.date, start, end))
        .fold<double>(0, (sum, e) => sum + e.amount);
  }

  double get statsBalance => statsIncome - statsExpense;

  List<Expense> getExpensesBetween(DateTime start, DateTime end) {
    return expenses.where((e) => _inStatsRange(e.date, start, end)).toList();
  }

  List<Expense> get filteredExpenses {
    final d = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);

    var list = expenses.where((e) {
      if (dateFilterMode != DateFilterMode.all) {
        final ed = DateTime(e.date.year, e.date.month, e.date.day);
        switch (dateFilterMode) {
          case DateFilterMode.day:
            if (ed != d) return false;
            break;
          case DateFilterMode.week:
            final start = d.subtract(Duration(days: d.weekday - 1));
            final end = start.add(const Duration(days: 6));
            if (ed.isBefore(start) || ed.isAfter(end)) return false;
            break;
          case DateFilterMode.month:
            if (e.date.year != selectedDate.year ||
                e.date.month != selectedDate.month) return false;
            break;
          case DateFilterMode.all:
            break;
        }
      }
      if (searchQuery.isNotEmpty) {
        if (!e.title.toLowerCase().contains(searchQuery)) return false;
      }
      if (selectedCategory != null && selectedCategory!.isNotEmpty) {
        if (e.category != selectedCategory) return false;
      }
      return true;
    }).toList();

    switch (sortBy) {
      case SortBy.dateDesc:
        list.sort((a, b) => b.date.compareTo(a.date));
        break;
      case SortBy.dateAsc:
        list.sort((a, b) => a.date.compareTo(b.date));
        break;
      case SortBy.amountHigh:
        list.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case SortBy.amountLow:
        list.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case SortBy.category:
        list.sort((a, b) => a.category.compareTo(b.category));
        break;
    }
    return list;
  }

  double get filteredTotal =>
      filteredExpenses.fold<double>(0, (sum, e) => sum + e.amount);

  /// Same calendar month (local time) for consistent balance calculation.
  static bool _isInThisMonth(DateTime date) {
    final now = DateTime.now();
    final local = date.isUtc ? date.toLocal() : date;
    return local.year == now.year && local.month == now.month;
  }

  double get thisMonthTotal {
    return expenses
        .where((e) => _isInThisMonth(e.date))
        .fold<double>(0, (sum, e) => sum + e.amount);
  }

  double get thisMonthIncome {
    return incomes
        .where((e) => _isInThisMonth(e.date))
        .fold<double>(0, (sum, e) => sum + e.amount);
  }

  double get thisMonthBalance => thisMonthIncome - thisMonthTotal;

  int get thisMonthCount {
    return expenses.where((e) => _isInThisMonth(e.date)).length;
  }

  Future<void> addExpense(Expense expense) async {
    await _db.insertExpense(expense);
    await loadExpenses();
  }

  Future<void> updateExpense(Expense expense) async {
    if (expense.id == null) return;
    await _db.updateExpense(expense);
    await loadExpenses();
  }

  Future<void> deleteExpense(int id) async {
    await _db.deleteExpense(id);
    await loadExpenses();
  }

  Future<void> addIncome(Income income) async {
    await _db.insertIncome(income);
    await loadExpenses();
  }

  Future<void> updateIncome(Income income) async {
    if (income.id == null) return;
    await _db.updateIncome(income);
    await loadExpenses();
  }

  Future<void> deleteIncome(int id) async {
    await _db.deleteIncome(id);
    await loadExpenses();
  }

  Future<void> clearAllData() async {
    await _db.clearAllData();
    recurringExpenses = [];
    await loadExpenses();
  }

  Future<void> addRecurringExpense(RecurringExpense r) async {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final firstDate = r.repeatType == 'monthly'
        ? _monthDate(
            r.startDate.year,
            r.startDate.month,
            r.dayOfMonth.clamp(1, 31),
          )
        : DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    final toSave = r.copyWith(
      lastAppliedDate: !firstDate.isAfter(today) ? firstDate : null,
    );
    await _db.insertRecurringExpense(toSave);
    if (!firstDate.isAfter(today)) {
      final e = Expense(
        id: null,
        title: r.title,
        amount: r.amount,
        category: r.category,
        date: firstDate,
        notes: r.notes,
      );
      await _db.insertExpense(e);
    }
    await loadExpenses();
  }

  Future<void> updateRecurringExpense(RecurringExpense r) async {
    await _db.updateRecurringExpense(r);
    recurringExpenses = await _db.getRecurringExpenses();
    notifyListeners();
  }

  Future<void> deleteRecurringExpense(int id) async {
    await _db.deleteRecurringExpense(id);
    await loadExpenses();
  }

  /// Export all data as JSON string for backup (no ids).
  String exportBackup(String currencySymbol, double monthlyBudget) {
    final data = {
      'version': 1,
      'exportDate': DateTime.now().toIso8601String(),
      'expenses': expenses.map((e) => {
        'title': e.title,
        'amount': e.amount,
        'category': e.category,
        'date': e.date.toIso8601String(),
        'notes': e.notes,
      }).toList(),
      'incomes': incomes.map((i) => {
        'title': i.title,
        'amount': i.amount,
        'date': i.date.toIso8601String(),
        'category': i.category,
      }).toList(),
      'recurring': recurringExpenses.map((r) => {
        'title': r.title,
        'amount': r.amount,
        'category': r.category,
        'notes': r.notes,
        'repeat_type': r.repeatType,
        'start_date': r.startDate.toIso8601String(),
        'day_of_month': r.dayOfMonth,
      }).toList(),
      'settings': {
        'currencySymbol': currencySymbol,
        'monthlyBudget': monthlyBudget,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Restore from backup JSON. Clears existing data, inserts backup, updates settings.
  Future<String?> restoreBackup(String jsonString, SettingsController settings) async {
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final version = data['version'] as int? ?? 1;
      if (version != 1) return 'Unsupported backup version: $version';

      final expensesList = data['expenses'] as List<dynamic>? ?? [];
      final incomesList = data['incomes'] as List<dynamic>? ?? [];
      final recurringList = data['recurring'] as List<dynamic>? ?? [];
      final settingsMap = data['settings'] as Map<String, dynamic>?;

      final expList = <Expense>[];
      for (final m in expensesList) {
        final map = m as Map<String, dynamic>;
        expList.add(Expense(
          id: null,
          title: map['title'] as String? ?? '',
          amount: (map['amount'] as num?)?.toDouble() ?? 0,
          category: map['category'] as String? ?? 'Other',
          date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
          notes: map['notes'] as String?,
        ));
      }
      final incList = <Income>[];
      for (final m in incomesList) {
        final map = m as Map<String, dynamic>;
        incList.add(Income(
          id: null,
          title: map['title'] as String? ?? 'Income',
          amount: (map['amount'] as num?)?.toDouble() ?? 0,
          date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
          category: map['category'] as String? ?? 'Other',
        ));
      }

      await _db.clearAllData();
      if (expList.isNotEmpty) await _db.insertExpensesBulk(expList);
      if (incList.isNotEmpty) await _db.insertIncomesBulk(incList);
      for (final m in recurringList) {
        final map = m as Map<String, dynamic>;
        final r = RecurringExpense(
          id: null,
          title: map['title'] as String? ?? '',
          amount: (map['amount'] as num?)?.toDouble() ?? 0,
          category: map['category'] as String? ?? 'Other',
          notes: map['notes'] as String?,
          repeatType: map['repeat_type'] as String? ?? 'monthly',
          startDate: DateTime.tryParse(map['start_date'] as String? ?? '') ?? DateTime.now(),
          dayOfMonth: (map['day_of_month'] as int?) ?? 1,
          lastAppliedDate: null,
        );
        await _db.insertRecurringExpense(r);
      }

      if (settingsMap != null) {
        final sym = settingsMap['currencySymbol'] as String?;
        if (sym != null && sym.isNotEmpty) await settings.setCurrency(sym);
        final budget = (settingsMap['monthlyBudget'] as num?)?.toDouble();
        if (budget != null && budget >= 0) await settings.setMonthlyBudget(budget);
      }

      await loadExpenses();
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
