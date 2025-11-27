import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import '../models/box_transaction.dart';

class BoxProvider with ChangeNotifier {
  late Box _box;
  bool _isInitialized = false;

  BoxProvider() {
    _initBox();
  }

  Future<void> _initBox() async {
    try {
      if (Hive.isBoxOpen('box')) {
        _box = Hive.box('box');
        _isInitialized = true;
        debugPrint('✅ BoxProvider initialized with ${_box.length} items');
      } else {
        await Future.delayed(const Duration(milliseconds: 500));
        if (Hive.isBoxOpen('box')) {
          _box = Hive.box('box');
          _isInitialized = true;
          debugPrint('✅ BoxProvider initialized after delay');
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('❌ BoxProvider init error: $e');
    }
  }

  // ✅ معالجة التحويل من JSON إلى BoxTransaction Objects
  List<BoxTransaction> get transactions {
    if (!_isInitialized) {
      return [];
    }

    final list = <BoxTransaction>[];

    for (var key in _box.keys) {
      try {
        final value = _box.get(key);
        
        if (value is String) {
          // JSON String من الكود الأصلي
          final json = jsonDecode(value) as Map<String, dynamic>;
          list.add(BoxTransaction.fromJson(json));
        } else if (value is Map) {
          // ✅ Map من النسخة الاحتياطية
          final map = Map<String, dynamic>.from(value as Map);
          list.add(BoxTransaction.fromJson(map));
        } else if (value is BoxTransaction) {
          // BoxTransaction object مباشر
          list.add(value);
        }
      } catch (e) {
        debugPrint('⚠️ Skipping invalid entry: $e');
      }
    }

    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double get currentBalance {
    final balance = transactions.fold(0.0, (sum, t) => sum + t.netAmount);
    debugPrint('💰 Current balance: $balance');
    return balance;
  }

  Future<bool> addTransaction({
    required String type,
    required double amount,
    required String source,
    String? referenceId,
    String? note,
    String? partyName,
    DateTime? date,
  }) async {
    debugPrint('🔵 addTransaction called: type=$type, amount=$amount');

    if (!_isInitialized) {
      debugPrint('⚠️ Not initialized, waiting...');
      await _initBox();
    }

    if (!_isInitialized) {
      debugPrint('❌ Still not initialized!');
      return false;
    }

    try {
      final transaction = BoxTransaction(
        id: const Uuid().v4(),
        date: date ?? DateTime.now(),
        type: type,
        amount: amount,
        source: source,
        referenceId: referenceId,
        note: note,
        partyName: partyName,
      );

      final jsonMap = transaction.toJson();
      final jsonString = jsonEncode(jsonMap);

      debugPrint('🔵 Saving JSON string...');

      await _box.put(transaction.id, jsonString);

      debugPrint('✅ Transaction saved! ID: ${transaction.id}');
      debugPrint('✅ Box now has ${_box.length} items');

      notifyListeners();
      return true;
    } catch (e, stack) {
      debugPrint('❌ Error adding transaction: $e');
      debugPrint('Stack trace: $stack');
      return false;
    }
  }

  Future<bool> deleteTransaction(String id) async {
    if (!_isInitialized) return false;

    try {
      await _box.delete(id);
      debugPrint('✅ Transaction deleted: $id');
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Error deleting: $e');
      return false;
    }
  }

  Future<void> deleteByReference(String referenceId) async {
    if (!_isInitialized) return;

    final toDelete = <String>[];

    for (var key in _box.keys) {
      try {
        final value = _box.get(key);
        Map<String, dynamic>? json;
        
        if (value is String) {
          json = jsonDecode(value) as Map<String, dynamic>;
        } else if (value is Map) {
          json = Map<String, dynamic>.from(value as Map);
        }
        
        if (json != null && json['referenceId'] == referenceId) {
          toDelete.add(key.toString());
        }
      } catch (e) {
        debugPrint('⚠️ Error checking entry: $e');
      }
    }

    debugPrint('🔵 Deleting ${toDelete.length} transactions for ref=$referenceId');

    for (var id in toDelete) {
      await _box.delete(id);
    }

    if (toDelete.isNotEmpty) {
      notifyListeners();
    }
  }

  // ✅ دالة مسح كل المعاملات
  Future<void> clear() async {
    if (!_isInitialized) return;

    try {
      await _box.clear();
      debugPrint('✅ All box transactions cleared!');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error clearing box: $e');
    }
  }

  // ✅ دالة للحصول على معاملات حسب النوع
  List<BoxTransaction> getByType(String type) {
    return transactions.where((t) => t.type == type).toList();
  }

  // ✅ دالة للحصول على معاملات حسب المصدر
  List<BoxTransaction> getBySource(String source) {
    return transactions.where((t) => t.source == source).toList();
  }

  // ✅ دالة للحصول على معاملات حسب الفترة الزمنية
  List<BoxTransaction> getByDateRange(DateTime start, DateTime end) {
    return transactions.where((t) {
      return t.date.isAfter(start.subtract(const Duration(days: 1))) &&
          t.date.isBefore(end.add(const Duration(days: 1)));
    }).toList();
  }

  // ✅ دالة لحساب الرصيد في فترة محددة
  double getBalanceForPeriod(DateTime start, DateTime end) {
    final periodTransactions = getByDateRange(start, end);
    return periodTransactions.fold(0.0, (sum, t) => sum + t.netAmount);
  }
}
