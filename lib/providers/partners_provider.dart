// lib/providers/partners_provider.dart
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import '../models/partner.dart';
import 'box_provider.dart';

class PartnersProvider with ChangeNotifier {
  static const String boxName = 'partners';
  static const String capitalLogBoxName = 'partner_capital_log';

  Box? _box;
  Box? _logBox;

  List<Partner> _partners = [];
  BoxProvider? _boxProvider;

  // ✅ Guard مضاف هنا عشان ميعملش Update وهمي
  void setBoxProvider(BoxProvider provider) {
    if (_boxProvider == provider) return;
    _boxProvider = provider;
  }

  List<Partner> get partners => _partners;

  double get totalProfitPercent => _partners.fold(0.0, (s, p) => s + p.profitPercent);
  double get totalManagementPercent => _partners.fold(0.0, (s, p) => s + p.managementPercent);
  
  bool get isValid => (totalProfitPercent + totalManagementPercent - 100).abs() < 0.01;

  double get totalAccumulatedProfit => _partners.fold(0.0, (s, p) => s + p.accumulatedProfit);
  double get totalCapital => _partners.fold(0.0, (s, p) => s + p.capitalBalance);

  // ─── Init ───
  Future<void> init() async {
    try {
      _box = Hive.isBoxOpen(boxName) ? Hive.box(boxName) : await Hive.openBox(boxName);
      _logBox = Hive.isBoxOpen(capitalLogBoxName)
          ? Hive.box(capitalLogBoxName)
          : await Hive.openBox(capitalLogBoxName);

      _loadFromBox();
    } catch (e) {
      debugPrint('PartnersProvider init error: $e');
    }
  }

  void _loadFromBox() {
    if (_box == null) return;
    
    final list = <Partner>[];
    for (var value in _box!.values) {
      try {
        if (value is String) {
          list.add(Partner.fromJson(jsonDecode(value)));
        } else if (value is Map) {
          list.add(Partner.fromJson(Map<String, dynamic>.from(value)));
        }
      } catch (e) {
        debugPrint('Skip partner: $e');
      }
    }
    _partners = list;
    Future.microtask(() => notifyListeners());
  }

  void reload() => _loadFromBox();

  Future<void> reset() async {
    _partners = [];
    notifyListeners();
    try {
      if (_box != null && _box!.isOpen) await _box!.clear();
    } catch (e) {
      debugPrint('Error clearing partners box: $e');
    }
    try {
      if (_logBox != null && _logBox!.isOpen) await _logBox!.clear();
    } catch (e) {
      debugPrint('Error clearing capital log box: $e');
    }
  }

  // ─── CRUD ───
  Future<Map<String, dynamic>> addPartner(Partner partner) async {
    if (_box == null) await init();
    if (_partners.any((p) => p.name.trim().toLowerCase() == partner.name.trim().toLowerCase())) {
      return {'success': false, 'message': 'اسم الشريك موجود مسبقاً'};
    }

    try {
      await _box!.put(partner.id, jsonEncode(partner.toJson()));
      _partners.add(partner);
      notifyListeners();
      return {'success': true, 'message': 'تم إضافة الشريك بنجاح'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updatePartner(Partner partner) async {
    if (_box == null) await init();
    if (_partners.any((p) => p.name.trim().toLowerCase() == partner.name.trim().toLowerCase() && p.id != partner.id)) {
      return {'success': false, 'message': 'اسم الشريك موجود مسبقاً لشريك آخر'};
    }

    try {
      await _box!.put(partner.id, jsonEncode(partner.toJson()));
      final index = _partners.indexWhere((p) => p.id == partner.id);
      if (index != -1) {
        _partners[index] = partner;
        notifyListeners();
      }
      return {'success': true, 'message': 'تم تحديث البيانات بنجاح'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<bool> deletePartner(String id) async {
    if (_box == null) await init();
    try {
      await _box!.delete(id);
      _partners.removeWhere((p) => p.id == id);
      
      if (_logBox != null) {
        final keys = _logBox!.keys.where((k) => k.toString().startsWith(id)).toList();
        for (var k in keys) {
          await _logBox!.delete(k);
        }
      }
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  String generateId() => const Uuid().v4();

  // ─── Capital Management ───
  Future<void> addCapital({
    required String partnerId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final index = _partners.indexWhere((p) => p.id == partnerId);
    if (index == -1) return;

    final p = _partners[index];
    final updated = Partner(
      id: p.id,
      name: p.name,
      managementPercent: p.managementPercent,
      profitPercent: p.profitPercent,
      isManager: p.isManager,
      createdAt: p.createdAt,
      capitalBalance: p.capitalBalance + amount,
      accumulatedProfit: p.accumulatedProfit,
    );

    await _box!.put(updated.id, jsonEncode(updated.toJson()));
    _partners[index] = updated;
    notifyListeners();

    await logTransaction(
      partnerId: partnerId,
      amount: amount,
      type: 'deposit',
      date: date,
      note: note ?? 'إيداع رأس مال',
    );

    if (_boxProvider != null) {
      await _boxProvider!.addTransaction(
        type: 'in',
        amount: amount,
        source: 'partner-deposit',
        referenceId: partnerId,
        note: note ?? 'إيداع رأس مال - ${p.name}',
        partyName: p.name,
      );
    }
  }

  Future<void> deductCapital({
    required String partnerId,
    required double amount,
    required DateTime date,
    String type = 'purchase',
    String? note,
    String? invoiceId,
  }) async {
    final index = _partners.indexWhere((p) => p.id == partnerId);
    if (index == -1) return;

    final p = _partners[index];
    final updated = Partner(
      id: p.id,
      name: p.name,
      managementPercent: p.managementPercent,
      profitPercent: p.profitPercent,
      isManager: p.isManager,
      createdAt: p.createdAt,
      capitalBalance: p.capitalBalance - amount,
      accumulatedProfit: p.accumulatedProfit,
    );

    await _box!.put(updated.id, jsonEncode(updated.toJson()));
    _partners[index] = updated;
    notifyListeners();

    await logTransaction(
      partnerId: partnerId,
      amount: -amount,
      type: type,
      date: date,
      note: note ?? (type == 'purchase' ? 'شراء بضاعة' : 'سحب رأس مال'),
      invoiceId: invoiceId,
    );

    if (type == 'withdrawal' && _boxProvider != null) {
      await _boxProvider!.addTransaction(
        type: 'out',
        amount: amount,
        source: 'partner-withdrawal',
        referenceId: partnerId,
        note: note ?? 'سحب رأس مال - ${p.name}',
        partyName: p.name,
      );
    }
  }

  Future<void> distributeInvoiceProfit({
    required double invoiceProfit,
    required String invoiceId,
    required DateTime date,
  }) async {
    if (_box == null) await init();
    if (_partners.isEmpty || invoiceProfit == 0) return;

    final distribution = calculateDistribution(invoiceProfit);

    for (var i = 0; i < _partners.length; i++) {
      final p = _partners[i];
      final share = distribution[p.id] ?? 0.0;
      if (share == 0) continue;

      final updated = Partner(
        id: p.id,
        name: p.name,
        managementPercent: p.managementPercent,
        profitPercent: p.profitPercent,
        isManager: p.isManager,
        createdAt: p.createdAt,
        capitalBalance: p.capitalBalance,
        accumulatedProfit: p.accumulatedProfit + share,
      );

      await _box!.put(updated.id, jsonEncode(updated.toJson()));
      _partners[i] = updated;

      await logTransaction(
        partnerId: p.id,
        amount: share,
        type: 'profit',
        date: date,
        note: 'توزيع أرباح فاتورة',
        invoiceId: invoiceId,
      );
    }
    Future.microtask(() => notifyListeners());
  }

  Future<bool> withdrawProfit({
    required String partnerId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final index = _partners.indexWhere((p) => p.id == partnerId);
    if (index == -1) return false;

    final p = _partners[index];
    if (p.accumulatedProfit < amount) return false;

    final updated = Partner(
      id: p.id,
      name: p.name,
      managementPercent: p.managementPercent,
      profitPercent: p.profitPercent,
      isManager: p.isManager,
      createdAt: p.createdAt,
      capitalBalance: p.capitalBalance,
      accumulatedProfit: p.accumulatedProfit - amount,
    );

    await _box!.put(updated.id, jsonEncode(updated.toJson()));
    _partners[index] = updated;
    notifyListeners();

    await logTransaction(
      partnerId: partnerId,
      amount: -amount,
      type: 'withdrawal',
      date: date,
      note: note ?? 'سحب أرباح',
    );

    if (_boxProvider != null) {
      await _boxProvider!.addTransaction(
        type: 'out',
        amount: amount,
        source: 'partner-withdrawal',
        referenceId: partnerId,
        note: note ?? 'سحب أرباح - ${p.name}',
        partyName: p.name,
      );
    }

    return true;
  }

  Future<bool> withdrawCapital({
    required String partnerId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final index = _partners.indexWhere((p) => p.id == partnerId);
    if (index == -1) return false;

    final p = _partners[index];
    if (p.capitalBalance < amount) return false;

    final updated = Partner(
      id: p.id,
      name: p.name,
      managementPercent: p.managementPercent,
      profitPercent: p.profitPercent,
      isManager: p.isManager,
      createdAt: p.createdAt,
      capitalBalance: p.capitalBalance - amount,
      accumulatedProfit: p.accumulatedProfit,
    );

    await _box!.put(updated.id, jsonEncode(updated.toJson()));
    _partners[index] = updated;
    notifyListeners();

    await logTransaction(
      partnerId: partnerId,
      amount: -amount,
      type: 'capital_withdrawal',
      date: date,
      note: note ?? 'سحب من رأس المال',
    );

    if (_boxProvider != null) {
      await _boxProvider!.addTransaction(
        type: 'out',
        amount: amount,
        source: 'partner-withdrawal',
        referenceId: partnerId,
        note: note ?? 'سحب من رأس المال - ${p.name}',
        partyName: p.name,
      );
    }
    return true;
  }

  Future<bool> reinvestProfit({
    required String partnerId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final index = _partners.indexWhere((p) => p.id == partnerId);
    if (index == -1) return false;

    final p = _partners[index];
    if (p.accumulatedProfit < amount) return false;

    final updated = Partner(
      id: p.id,
      name: p.name,
      managementPercent: p.managementPercent,
      profitPercent: p.profitPercent,
      isManager: p.isManager,
      createdAt: p.createdAt,
      capitalBalance: p.capitalBalance + amount,
      accumulatedProfit: p.accumulatedProfit - amount,
    );

    await _box!.put(updated.id, jsonEncode(updated.toJson()));
    _partners[index] = updated;
    notifyListeners();

    await logTransaction(
      partnerId: partnerId,
      amount: amount,
      type: 'reinvest',
      date: date,
      note: note ?? 'إعادة استثمار أرباح',
    );

    return true;
  }

  // ─── Log ───
  Future<void> logTransaction({
    required String partnerId,
    required double amount,
    required String type,
    required DateTime date,
    String? note,
    String? invoiceId,
  }) async {
    if (_logBox == null) return;

    final id = const Uuid().v4();
    await _logBox!.put(
      '${partnerId}_$id',
      jsonEncode({
        'id': id,
        'partnerId': partnerId,
        'amount': amount,
        'type': type,
        'date': date.toIso8601String(),
        'note': note,
        'invoiceId': invoiceId,
      }),
    );
  }

  List<Map<String, dynamic>> getCapitalTransactions(String partnerId) {
    if (_logBox == null) return [];
    final result = <Map<String, dynamic>>[];
    for (var key in _logBox!.keys) {
      if (key.toString().startsWith(partnerId)) {
        try {
          final raw = _logBox!.get(key);
          if (raw is String) {
            result.add(Map<String, dynamic>.from(jsonDecode(raw)));
          }
        } catch (_) {}
      }
    }
    result.sort((a, b) => DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));
    return result;
  }

  double getPartnerCapitalBalance(String partnerId) {
    final partner = _partners.firstWhereOrNull((p) => p.id == partnerId);
    return partner?.capitalBalance ?? 0.0;
  }

  double getPartnerAccumulatedProfit(String partnerId) {
    final partner = _partners.firstWhereOrNull((p) => p.id == partnerId);
    return partner?.accumulatedProfit ?? 0.0;
  }

  Map<String, double> calculateDistribution(double netProfit) {
    final result = <String, double>{};
    if (_partners.isEmpty) return result;

    double managementTotal = 0;
    for (var p in _partners) {
      if (p.managementPercent > 0) {
        final mgmt = netProfit * (p.managementPercent / 100);
        managementTotal += mgmt;
        result[p.id] = (result[p.id] ?? 0) + mgmt;
      }
    }

    final remaining = netProfit - managementTotal;
    for (var p in _partners) {
      if (p.profitPercent > 0) {
        final share = remaining * (p.profitPercent / 100);
        result[p.id] = (result[p.id] ?? 0) + share;
      }
    }
    return result;
  }
}

extension ListExt<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}
