import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/payment.dart';

class PaymentsProvider with ChangeNotifier {
  final Box<Payment> _box;
  PaymentsProvider(this._box);

  double _openingCashBalance = 0.0;
  double get openingCashBalance => _openingCashBalance;
  set openingCashBalance(double v) {
    _openingCashBalance = (v.isNaN || v.isInfinite) ? 0.0 : v;
    notifyListeners();
  }

  // ✅ معالجة التحويل من JSON إلى Payment Objects
  List<Payment> get all {
    try {
      final convertedPayments = <Payment>[];

      for (var value in _box.values) {
        try {
          convertedPayments.add(value);
                } catch (e) {
          debugPrint('⚠️ Skip payment item: $e');
        }
      }

      convertedPayments.sort((a, b) => b.date.compareTo(a.date));
      return convertedPayments;
    } catch (e) {
      debugPrint('❌ Error loading payments: $e');
      return [];
    }
  }

  // ✅ تحويل Map إلى Payment
  static Payment _mapToPayment(Map<String, dynamic> map) {
    return Payment(
      id: map['id']?.toString() ?? '',
      date: _toDateTime(map['date']),
      type: map['type']?.toString() ?? Payment.typeReceipt,
      partyType: map['partyType']?.toString() ?? Payment.partyGeneral,
      partyId: map['partyId']?.toString(),
      method: map['method']?.toString() ?? Payment.methodCash,
      amount: _toDouble(map['amount']),
      note: map['note']?.toString(),
      invoiceId: map['invoiceId']?.toString(),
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
      } catch (e) {
        return DateTime.now();
      }
    }
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  List<Payment> get payments => all;

  final _uuid = const Uuid();
  String newId() => _uuid.v4();

  Future<Map<String, dynamic>> addReceipt({
    DateTime? date,
    required String method,
    required double amount,
    String partyType = Payment.partyGeneral,
    String? partyId,
    String? note,
    String? invoiceId,
  }) async {
    debugPrint('🔍 addReceipt called:');
    debugPrint('  - partyType: $partyType');
    debugPrint('  - partyId: $partyId');
    debugPrint('  - amount: $amount');
    debugPrint('  - Box length before: ${_box.length}');
    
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
    
    debugPrint('  - Box length after: ${_box.length}');
    debugPrint('  - Result: $result');
    
    return result;
  }

  // ✅ تم التصحيح: استخدام paymentType بدلاً من تجاهله
  Future<Map<String, dynamic>> addPayment({
    DateTime? date,
    required String method,
    required double amount,
    String partyType = Payment.partyGeneral,
    String? partyId,
    String? note,
    String? invoiceId,
    required String paymentType,  // 'receipt' أو 'payment'
  }) async {
    // ✅ حدد النوع بناءً على paymentType
    final type = paymentType.toLowerCase().trim() == 'receipt' 
      ? Payment.typeReceipt 
      : Payment.typePayment;
    
    return _add(
      Payment(
        id: newId(),
        date: date ?? DateTime.now(),
        type: type,  // ✅ استخدم النوع الصحيح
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
      return {'success': true, 'message': 'تم حفظ السند بنجاح', 'paymentId': p.id};
    } catch (e) {
      return {'success': false, 'message': 'فشل الحفظ: $e'};
    }
  }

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

  double get cashIn => all
      .where((p) => p.method == Payment.methodCash && p.type == Payment.typeReceipt)
      .fold(0.0, (s, p) => s + p.amount);

  double get cashOut => all
      .where((p) => p.method == Payment.methodCash && p.type == Payment.typePayment)
      .fold(0.0, (s, p) => s + p.amount);

  double get cashBalance => openingCashBalance + cashIn - cashOut;

  double get bankIn => all
      .where((p) => p.method == Payment.methodBank && p.type == Payment.typeReceipt)
      .fold(0.0, (s, p) => s + p.amount);

  double get bankOut => all
      .where((p) => p.method == Payment.methodBank && p.type == Payment.typePayment)
      .fold(0.0, (s, p) => s + p.amount);

  double get bankBalance => bankIn - bankOut;

  List<Payment> filter({
    DateTime? from,
    DateTime? to,
    String? method,
    String? type,
    String? partyType,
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

  Map<String, double> totalsForPeriod({
    DateTime? from,
    DateTime? to,
    String? method,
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
