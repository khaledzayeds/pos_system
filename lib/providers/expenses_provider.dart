// lib/providers/expenses_provider.dart
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';

class ExpensesProvider extends ChangeNotifier {
  late Box<Expense> _expensesBox;
  bool _initialized = false;

  List<Expense> get expenses => _initialized ? _expensesBox.values.toList() : [];

  Future<void> init() async {
    if (_initialized) return;
    try {
      _expensesBox = Hive.box<Expense>('expenses');
      _initialized = true;
      notifyListeners();
    } catch (e) {
      print('Error initializing expenses: $e');
    }
  }

  Future<void> addExpense({
    required DateTime date,
    required String category,
    required double amount,
    String? note,
  }) async {
    if (!_initialized) await init();
    
    final expense = Expense(
      id: const Uuid().v4(),
      date: date,
      category: category,
      amount: amount,
      note: note,
    );
    await _expensesBox.add(expense);
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    if (!_initialized) await init();
    
    final key = _expensesBox.values
        .toList()
        .indexWhere((e) => e.id == id);
    if (key != -1) {
      await _expensesBox.deleteAt(key);
      notifyListeners();
    }
  }

  List<Expense> getExpensesByCategory(String category) {
    return expenses.where((e) => e.category == category).toList();
  }

  double getTotalByCategory(String category) {
    return getExpensesByCategory(category)
        .fold(0, (sum, e) => sum + e.amount);
  }

  double getTotalExpenses() {
    return expenses.fold(0, (sum, e) => sum + e.amount);
  }
}
