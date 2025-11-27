import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/supplier.dart';
import '../database/hive_service.dart';

class SuppliersProvider extends ChangeNotifier {
  late Box _box;
  List<Supplier> _suppliers = [];
  bool _isLoading = false;

  SuppliersProvider() {
    _box = HiveService.getBox(HiveService.suppliersBox);
    loadSuppliers();
  }

  List<Supplier> get suppliers => _suppliers;
  bool get isLoading => _isLoading;
  int get suppliersCount => _suppliers.length;

  // ✅ معالجة التحويل من JSON إلى Supplier Objects
  void loadSuppliers() {
    _isLoading = true;
    notifyListeners();

    try {
      final convertedSuppliers = <Supplier>[];

      for (var value in _box.values) {
        try {
          if (value is Supplier) {
            convertedSuppliers.add(value);
          } else if (value is Map) {
            final map = Map<String, dynamic>.from(value as Map);
            convertedSuppliers.add(_mapToSupplier(map));
          }
        } catch (e) {
          debugPrint('⚠️ Skip supplier item: $e');
        }
      }

      _suppliers = convertedSuppliers;
      debugPrint('✅ Loaded ${_suppliers.length} suppliers');
    } catch (e) {
      debugPrint('❌ Error loading suppliers: $e');
      _suppliers = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  // ✅ تحويل Map إلى Supplier
  static Supplier _mapToSupplier(Map<String, dynamic> map) {
    return Supplier(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString(),
      email: map['email']?.toString(),
      address: map['address']?.toString(),
      balance: _toDouble(map['balance']),
      notes: map['notes']?.toString(),
      createdAt: _toDateTime(map['createdAt']),
      updatedAt: _toDateTime(map['updatedAt']),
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

  bool isNameDuplicate(String name, {String? excludeId}) {
    return _suppliers.any((s) => 
      s.name.trim().toLowerCase() == name.trim().toLowerCase() && 
      s.id != excludeId
    );
  }

  bool isPhoneDuplicate(String? phone, {String? excludeId}) {
    if (phone == null || phone.isEmpty) return false;
    return _suppliers.any((s) => 
      s.phone?.trim() == phone.trim() && 
      s.id != excludeId
    );
  }

  Future<Map<String, dynamic>> addSupplier(Supplier supplier) async {
    try {
      if (isNameDuplicate(supplier.name)) {
        return {'success': false, 'message': 'هذا الاسم موجود بالفعل!'};
      }

      if (isPhoneDuplicate(supplier.phone)) {
        return {'success': false, 'message': 'رقم الهاتف هذا مستخدم بالفعل!'};
      }

      await _box.put(supplier.id, supplier);
      _suppliers.add(supplier);
      notifyListeners();
      return {'success': true, 'message': 'تم إضافة المورد بنجاح'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء الحفظ'};
    }
  }

  Future<Map<String, dynamic>> updateSupplier(Supplier supplier) async {
    try {
      if (isNameDuplicate(supplier.name, excludeId: supplier.id)) {
        return {'success': false, 'message': 'هذا الاسم موجود بالفعل!'};
      }

      if (isPhoneDuplicate(supplier.phone, excludeId: supplier.id)) {
        return {'success': false, 'message': 'رقم الهاتف هذا مستخدم بالفعل!'};
      }

      supplier.updatedAt = DateTime.now();
      await _box.put(supplier.id, supplier);
      int index = _suppliers.indexWhere((s) => s.id == supplier.id);
      if (index != -1) {
        _suppliers[index] = supplier;
        notifyListeners();
      }
      return {'success': true, 'message': 'تم التعديل بنجاح'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء التعديل'};
    }
  }

  // ✅ دالة لتحديث الرصيد فقط
  Future<bool> updateSupplierBalance(String id, double newBalance) async {
    try {
      final supplier = _box.get(id);
      if (supplier == null) {
        debugPrint('Supplier not found: $id');
        return false;
      }

      supplier.balance = newBalance;
      supplier.updatedAt = DateTime.now();
      await _box.put(id, supplier);
      
      int index = _suppliers.indexWhere((s) => s.id == id);
      if (index != -1) {
        _suppliers[index] = supplier;
        notifyListeners();
      }
      
      debugPrint('✅ Supplier balance updated: $id -> $newBalance');
      return true;
    } catch (e) {
      debugPrint('❌ Error updating supplier balance: $e');
      return false;
    }
  }

  Future<bool> deleteSupplier(String id) async {
    try {
      await _box.delete(id);
      _suppliers.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  String generateId() {
    return const Uuid().v4();
  }

  Supplier? getSupplierById(String id) {
    try {
      return _box.get(id);
    } catch (e) {
      return null;
    }
  }
}
