import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _budgetKey = 'monthly_budget';
const String _currencyKey = 'currency';

class SettingsController extends ChangeNotifier {
  double _monthlyBudget = 0;
  String _currencySymbol = '₹';

  double get monthlyBudget => _monthlyBudget;
  String get currencySymbol => _currencySymbol;

  static const List<Map<String, String>> currencies = [
    {'symbol': '₹', 'name': 'INR (₹)'},
    {'symbol': '\$', 'name': 'USD (\$)'},
    {'symbol': '€', 'name': 'EUR (€)'},
    {'symbol': '£', 'name': 'GBP (£)'},
  ];

  SettingsController() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _monthlyBudget = prefs.getDouble(_budgetKey) ?? 0;
    _currencySymbol = prefs.getString(_currencyKey) ?? '₹';
    notifyListeners();
  }

  Future<void> setMonthlyBudget(double value) async {
    _monthlyBudget = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_budgetKey, value);
  }

  Future<void> setCurrency(String symbol) async {
    _currencySymbol = symbol;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyKey, symbol);
  }
}
