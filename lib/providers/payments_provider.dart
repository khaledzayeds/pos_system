import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/payment.dart';

class PaymentsProvider with ChangeNotifier {
  final Box<Payment> _box;
  PaymentsProvider(this._box);

  // رصيد افتتاحي اختياري للخزينة (يمكن تحميله من settings لاحقاً)
  double _openingCashBalance = 0.0;
  double get openingCashBalance => _openingCashBalance;
  set openingCashBalance(double v) {
    _openingCashBalance = (v.isNaN || v.isInfinite) ? 0.0 : v;
    notifyListeners();
  }

  // قائمة مرتبة تنازلياً بالتاريخ
  List<Payment> get all {
    final list = _box.values.toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  // ✅ إضافة getter ثاني بنفس الوظيفة (للتوافق)
  List<Payment> get payments => all;

  // إنشاء معرفات
  final _uuid = const Uuid();
  String newId() => _uuid.v4();

  // إضافات مختصرة
  Future<Map<String, dynamic>> addReceipt({
  DateTime? date,
  required String method,
  required double amount,
  String partyType = Payment.partyGeneral,
  String? partyId,
  String? note,
  String? invoiceId,
}) async {
  print('🔍 addReceipt called:');
  print('  - partyType: $partyType');
  print('  - partyId: $partyId');
  print('  - amount: $amount');
  print('  - Box length before: ${_box.length}');
  
  final result = await _add(
    Payment(
      id: newId(),
      date: date ?? DateTime.now(),
      type: Payment.typeReceipt,
      partyType: partyType,
      partyId: partyType == Payment.partyGeneral ? null : partyId,
      method: method,
      amount: amount,
      note: note,
      invoiceId: invoiceId,
    ),
  );
  
  print('  - Box length after: ${_box.length}');
  print('  - Result: $result');
  
  return result;
}


  Future<Map<String, dynamic>> addPayment({
    DateTime? date,
    required String method, // 'cash' | 'bank'
    required double amount,
    String partyType = Payment.partyGeneral, // 'customer'|'supplier'|'general'
    String? partyId, // required if not 'general'
    String? note,
    String? invoiceId,
    required String paymentType,
  }) async {
    return _add(
      Payment(
        id: newId(),
        date: date ?? DateTime.now(),
        type: Payment.typePayment,
        partyType: partyType,
        partyId: partyType == Payment.partyGeneral ? null : partyId,
        method: method,
        amount: amount,
        note: note,
        invoiceId: invoiceId,
      ),
    );
  }

  Future<Map<String, dynamic>> _add(Payment p) async {
    try {
      if (p.amount <= 0 || p.amount.isNaN || p.amount.isInfinite) {
        return {'success': false, 'message': 'المبلغ يجب أن يكون أكبر من صفر'};
      }
      if (p.partyType != Payment.partyGeneral &&
          (p.partyId == null || p.partyId!.isEmpty)) {
        return {'success': false, 'message': 'المستفيد مطلوب (عميل/مورد)'};
      }
      await _box.put(p.id, p);
      notifyListeners();
      return {'success': true, 'message': 'تم حفظ السند بنجاح', 'id': p.id};
    } catch (e) {
      return {'success': false, 'message': 'فشل الحفظ: $e'};
    }
  }

  // تحديث/حذف
  Future<Map<String, dynamic>> update(Payment p) async {
    try {
      await _box.put(p.id, p);
      notifyListeners();
      return {'success': true, 'message': 'تم تحديث السند'};
    } catch (e) {
      return {'success': false, 'message': 'فشل التحديث: $e'};
    }
  }

  Future<Map<String, dynamic>> delete(String id) async {
    try {
      await _box.delete(id);
      notifyListeners();
      return {'success': true, 'message': 'تم حذف السند'};
    } catch (e) {
      return {'success': false, 'message': 'فشل الحذف: $e'};
    }
  }

  Payment? getById(String id) => _box.get(id);

  // إجماليات الخزينة (نقدي)
  double get cashIn => _box.values
      .where((p) => p.method == Payment.methodCash && p.type == Payment.typeReceipt)
      .fold(0.0, (s, p) => s + p.amount);

  double get cashOut => _box.values
      .where((p) => p.method == Payment.methodCash && p.type == Payment.typePayment)
      .fold(0.0, (s, p) => s + p.amount);

  double get cashBalance => openingCashBalance + cashIn - cashOut;

  // إجماليات البنك (اختياري)
  double get bankIn => _box.values
      .where((p) => p.method == Payment.methodBank && p.type == Payment.typeReceipt)
      .fold(0.0, (s, p) => s + p.amount);

  double get bankOut => _box.values
      .where((p) => p.method == Payment.methodBank && p.type == Payment.typePayment)
      .fold(0.0, (s, p) => s + p.amount);

  double get bankBalance => bankIn - bankOut;

  // فلترة مرنة
  List<Payment> filter({
    DateTime? from,
    DateTime? to,
    String? method, // 'cash'|'bank'
    String? type, // 'receipt'|'payment'
    String? partyType, // 'customer'|'supplier'|'general'
    String? partyId,
    String? invoiceId,
  }) {
    bool inRange(DateTime d) {
      final okFrom = from == null || !d.isBefore(DateTime(from.year, from.month, from.day));
      final okTo = to == null || !d.isAfter(DateTime(to.year, to.month, to.day, 23, 59, 59, 999));
      return okFrom && okTo;
    }

    final list = all.where((p) {
      if (from != null || to != null) {
        if (!inRange(p.date)) return false;
      }
      if (method != null && p.method != method) return false;
      if (type != null && p.type != type) return false;
      if (partyType != null && p.partyType != partyType) return false;
      if (partyId != null && (p.partyId ?? '') != partyId) return false;
      if (invoiceId != null && (p.invoiceId ?? '') != invoiceId) return false;
      return true;
    }).toList();

    return list;
  }

  // كشف حساب لطرف معين
  List<Payment> ledgerForParty({
    required String partyType,
    required String partyId,
    DateTime? from,
    DateTime? to,
  }) {
    return filter(
      partyType: partyType,
      partyId: partyId,
      from: from,
      to: to,
    );
  }

  // تجميع سريع للفترة
  Map<String, double> totalsForPeriod({
    DateTime? from,
    DateTime? to,
    String? method, // null لكل الطرق
  }) {
    final list = filter(from: from, to: to, method: method);
    final inSum = list
        .where((p) => p.type == Payment.typeReceipt)
        .fold(0.0, (s, p) => s + p.amount);
    final outSum = list
        .where((p) => p.type == Payment.typePayment)
        .fold(0.0, (s, p) => s + p.amount);
    return {
      'in': inSum,
      'out': outSum,
      'net': inSum - outSum,
    };
  }

  // تصدير CSV صفوف (للتقارير/الطباعة)
  List<List<String>> exportCsvRows({
    DateTime? from,
    DateTime? to,
    String? method,
    String? type,
    String? partyType,
  }) {
    final header = [
      'id',
      'date',
      'type',
      'method',
      'partyType',
      'partyId',
      'amount',
      'invoiceId',
      'note',
    ];
    final rows = <List<String>>[header];
    final list = filter(
      from: from,
      to: to,
      method: method,
      type: type,
      partyType: partyType,
    );
    for (final p in list) {
      rows.add([
        p.id,
        p.date.toIso8601String(),
        p.type,
        p.method,
        p.partyType,
        p.partyId ?? '',
        p.amount.toStringAsFixed(2),
        p.invoiceId ?? '',
        p.note ?? '',
      ]);
    }
    return rows;
  }
}
