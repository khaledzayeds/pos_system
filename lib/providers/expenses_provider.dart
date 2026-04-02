import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:meezan/providers/box_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/expense.dart';


class ExpensesProvider extends ChangeNotifier {
  late Box<Expense> expensesBox;
  bool initialized = false;
  BoxProvider? boxProvider;

  List<Expense> get expenses {
    if (!initialized) return [];

    try {
      final convertedExpenses = <Expense>[];

      for (var value in expensesBox.values) {
        try {
          convertedExpenses.add(value);
                } catch (e) {
          debugPrint('Skip expense item: $e');
        }
      }

      return convertedExpenses;
    } catch (e) {
      debugPrint('Error loading expenses: $e');
      return [];
    }
  }

  static Expense mapToExpense(Map<String, dynamic> map) {
    return Expense(
      id: map['id']?.toString() ?? '',
      date: toDateTime(map['date']),
      category: map['category']?.toString() ?? '',
      amount: toDouble(map['amount']),
      note: map['note']?.toString(),
    );
  }

  static double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static DateTime toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  void setBoxProvider(BoxProvider provider) {
    boxProvider = provider;
  }

  Future<void> init({bool forceReload = false}) async {
    if (initialized && !forceReload) return;

    try {
      initialized = false;

      if (Hive.isBoxOpen('expenses')) {
        expensesBox = Hive.box<Expense>('expenses');
      } else {
        expensesBox = await Hive.openBox<Expense>('expenses');
      }

      initialized = true;
      debugPrint(
        'ExpensesProvider initialized with ${expensesBox.length} raw items',
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing expenses: $e');
    }
  }

  Future<void> reloadExpenses() async {
    await init(forceReload: true);
  }

  Future<bool> addExpense(void param0, {
    required DateTime date,
    required String category,
    required double amount,
    String? note,
  }) async {
    if (!initialized) await init();

    try {
      final expenseId = const Uuid().v4();

      final expense = Expense(
        id: expenseId,
        date: date,
        category: category,
        amount: amount,
        note: note,
      );

      await expensesBox.add(expense);

      if (boxProvider != null) {
        await boxProvider!.addTransaction(
          type: 'out',
          amount: amount,
          source: 'expense',
          referenceId: expenseId,
          note: '$category${note != null ? ' - $note' : ''}',
          date: date,
        );
      }

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding expense: $e');
      return false;
    }
  }

  Future<bool> deleteExpense(String id) async {
    if (!initialized) await init();

    try {
      if (boxProvider != null) {
        await boxProvider!.deleteByReference(id);
      }

      final values = expensesBox.values.toList();
      final index = values.indexWhere((e) => e.id == id);

      if (index != -1) {
        await expensesBox.deleteAt(index);
        notifyListeners();
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Error deleting expense: $e');
      return false;
    }
  }

  List<Expense> getExpensesByCategory(String category) {
    return expenses.where((e) => e.category == category).toList();
  }

  double getTotalByCategory(String category) {
    return getExpensesByCategory(category).fold(0.0, (sum, e) => sum + e.amount);
  }

  double getTotalExpenses() {
    return expenses.fold(0.0, (sum, e) => sum + e.amount);
  }

  Future<void> clear() async {
    if (!initialized) await init();

    try {
      await expensesBox.clear();

      if (boxProvider != null) {
        await boxProvider!.clear();
      }

      debugPrint('All expenses cleared!');
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing expenses: $e');
    }
  }

  List<Expense> getExpensesByDateRange(DateTime start, DateTime end) {
    return expenses.where((expense) {
      final d = expense.date;
      return d.isAfter(start.subtract(const Duration(days: 1))) &&
          d.isBefore(end.add(const Duration(days: 1)));
    }).toList();
  }
}
