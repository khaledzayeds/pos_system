import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import '../models/box_transaction.dart';
import '../screens/finance/chart_of_accounts.dart';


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

  // ══════ Transactions Getter ══════

  List<BoxTransaction> get transactions {
    if (!_isInitialized) return [];

    final list = <BoxTransaction>[];

    for (var key in _box.keys) {
      try {
        final value = _box.get(key);

        if (value is String) {
          final json = jsonDecode(value) as Map<String, dynamic>;
          list.add(BoxTransaction.fromJson(json));
        } else if (value is Map) {
          final map = Map<String, dynamic>.from(value);
          list.add(BoxTransaction.fromJson(map));
        } else if (value is BoxTransaction) {
          list.add(value);
        }
      } catch (e) {
        debugPrint('⚠️ Skipping invalid entry: $e');
      }
    }

    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  // ══════ Getters ══════

  // إجمالي الخزنة بس (عشان لو حبيت تعرضه لوحده)
  double get currentBalance {
    return getAccountBalance(Accounts.cash);
  }

  // ✅ جديد: رصيد حساب معين بناءً على طبيعته في شجرة الحسابات
  double getAccountBalance(String accountId) {
  final accountTransactions = transactions.where((t) => t.accountId == accountId);
  
  double balance = 0.0;
  
  for (var t in accountTransactions) {
    if (t.type == 'in') {
      balance += t.amount;
    } else if (t.type == 'out') {
      balance -= t.amount;
    }
  }

  // نعكس الإشارة لو الحساب طبيعته دائن (مثل الإيرادات، الخصوم، رأس المال)
  // عشان الميزانية تتوازن صح
  if (accountId.startsWith('2') || accountId.startsWith('3') || accountId.startsWith('4') || accountId == '1025') {
    return -balance; 
  }

  return balance;
}

  // قائمة الحسابات اللي عليها حركات
  List<String> get activeAccounts {
    return transactions.map((t) => t.accountId).toSet().toList();
  }

  bool hasSufficientBalance(double amount, {String accountId = Accounts.cash}) {
    return getAccountBalance(accountId) >= amount;
  }

  // ══════ Add Single Transaction (محتفظين بيها عشان التوافق مع القديم) ══════

  Future<bool> addTransaction({
    required String type,
    required double amount,
    required String source,
    String? referenceId,
    String? note,
    String? partyName,
    DateTime? date,
    String accountId = Accounts.cash, 
  }) async {
    if (!_isInitialized) await _initBox();
    if (!_isInitialized) return false;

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
        accountId: accountId,
      );

      final jsonMap = transaction.toJson();
      final jsonString = jsonEncode(jsonMap);

      await _box.put(transaction.id, jsonString);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Error adding transaction: $e');
      return false;
    }
  }

  // ══════ ✅ QuickBooks Core: إضافة قيد يومية مزدوج (Journal Entry) ══════
  
  Future<bool> addJournalEntry({
    required double amount,
    required String debitAccountId,  // الحساب المدين (اللي زاد/أخد)
    required String creditAccountId, // الحساب الدائن (اللي نقص/عطى)
    required String source,          // نوع العملية (sale, purchase, opening_balance, ...)
    String? referenceId,
    String? note,
    String? partyName,
    DateTime? date,
  }) async {
    if (amount <= 0) return false;
    
    final String sharedRef = referenceId ?? const Uuid().v4();
    final DateTime entryDate = date ?? DateTime.now();

    // 1. تسجيل الطرف المدين (Debit) -> نوع الحركة 'in'
    final successDebit = await addTransaction(
      type: 'in',
      amount: amount,
      source: source,
      accountId: debitAccountId,
      referenceId: sharedRef,
      note: note,
      partyName: partyName,
      date: entryDate,
    );

    // 2. تسجيل الطرف الدائن (Credit) -> نوع الحركة 'out'
    if (successDebit) {
      final successCredit = await addTransaction(
        type: 'out',
        amount: amount,
        source: source,
        accountId: creditAccountId,
        referenceId: sharedRef,
        note: note,
        partyName: partyName,
        date: entryDate,
      );
      return successCredit;
    }
    return false;
  }

  // ══════ Delete Transaction ══════

  Future<bool> deleteTransaction(String id) async {
    if (!_isInitialized) return false;
    try {
      await _box.delete(id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  // ══════ Delete By Reference ══════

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
          json = Map<String, dynamic>.from(value);
        }

        if (json != null && json['referenceId'] == referenceId) {
          toDelete.add(key.toString());
        }
      } catch (e) {}
    }

    for (var id in toDelete) {
      await _box.delete(id);
    }

    if (toDelete.isNotEmpty) {
      notifyListeners();
    }
  }

  // ══════ Clear All ══════

  Future<void> clear() async {
    if (!_isInitialized) return;
    try {
      await _box.clear();
      notifyListeners();
    } catch (e) {}
  }

  // ══════ Filter Helpers ══════

  List<BoxTransaction> getByType(String type) => transactions.where((t) => t.type == type).toList();
  List<BoxTransaction> getBySource(String source) => transactions.where((t) => t.source == source).toList();
  List<BoxTransaction> getByAccount(String accountId) => transactions.where((t) => t.accountId == accountId).toList();
  
  List<BoxTransaction> getByDateRange(DateTime start, DateTime end, {String? accountId}) {
    var filtered = transactions.where((t) {
      return t.date.isAfter(start.subtract(const Duration(days: 1))) &&
          t.date.isBefore(end.add(const Duration(days: 1)));
    }).toList();

    if (accountId != null) {
      filtered = filtered.where((t) => t.accountId == accountId).toList();
    }
    return filtered;
  }
}