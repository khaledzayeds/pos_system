import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import 'box_provider.dart';

class ExpensesProvider extends ChangeNotifier {
  late Box<Expense> _expensesBox;
  bool _initialized = false;
  BoxProvider? _boxProvider;

  // ✅ إرجاع قائمة مصروفات Typed مع دعم التحويل من Map (للبيانات القديمة)
  List<Expense> get expenses {
    if (!_initialized) return [];

    try {
      final convertedExpenses = <Expense>[];

      for (var value in _expensesBox.values) {
        try {
          if (value is Expense) {
            convertedExpenses.add(value);
          } else if (value is Map) {
            final map = Map<String, dynamic>.from(value as Map);
            convertedExpenses.add(_mapToExpense(map));
          }
        } catch (e) {
          debugPrint('⚠️ Skip expense item: $e');
        }
      }

      return convertedExpenses;
    } catch (e) {
      debugPrint('❌ Error loading expenses: $e');
      return [];
    }
  }

  // ✅ تحويل Map إلى Expense (للبيانات القديمة المخزنة كـ Map/JSON)
  static Expense _mapToExpense(Map<String, dynamic> map) {
    return Expense(
      id: map['id']?.toString() ?? '',
      date: _toDateTime(map['date']),
      category: map['category']?.toString() ?? '',
      amount: _toDouble(map['amount']),
      note: map['note']?.toString(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return DateTime.now();
  }

  void setBoxProvider(BoxProvider provider) {
    _boxProvider = provider;
  }

  // ✅ تهيئة الـ Box بدون إعادة فتحه (HiveService فاتحه كـ Box<Expense>)
  Future<void> init() async {
    if (_initialized) return;

    try {
      _expensesBox = Hive.box<Expense>('expenses');
      _initialized = true;
      debugPrint(
          '✅ ExpensesProvider initialized with ${_expensesBox.length} raw items');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error initializing expenses: $e');
    }
  }

  Future<bool> addExpense({
    required DateTime date,
    required String category,
    required double amount,
    String? note,
  }) async {
    if (!_initialized) await init();

    try {
      final expenseId = const Uuid().v4();
      final expense = Expense(
        id: expenseId,
        date: date,
        category: category,
        amount: amount,
        note: note,
      );

      await _expensesBox.add(expense);

      // ✅ تحديث الصندوق
      if (_boxProvider != null) {
        await _boxProvider!.addTransaction(
          type: 'out',
          amount: amount,
          source: 'expense',
          referenceId: expenseId,
          note: 'مصروف: $category${note != null ? ' - $note' : ''}',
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
    if (!_initialized) await init();

    try {
      // حذف من الصندوق أولاً
      if (_boxProvider != null) {
        await _boxProvider!.deleteByReference(id);
      }

      // إيجاد الـ key داخل Box<Expense>
      final values = _expensesBox.values.toList();
      final index = values.indexWhere((e) => e.id == id);
      if (index != -1) {
        await _expensesBox.deleteAt(index);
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
    return getExpensesByCategory(category)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double getTotalExpenses() {
    return expenses.fold(0.0, (sum, e) => sum + e.amount);
  }

  // ✅ مسح كل المصروفات + حركات الصندوق المرتبطة
  Future<void> clear() async {
    if (!_initialized) await init();

    try {
      await _expensesBox.clear();

      if (_boxProvider != null) {
        await _boxProvider!.clear();
      }

      debugPrint('✅ All expenses cleared!');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error clearing expenses: $e');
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
