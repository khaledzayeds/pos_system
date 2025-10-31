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

  void loadSuppliers() {
    _isLoading = true;
    notifyListeners();
    _suppliers = _box.values.cast<Supplier>().toList();
    _isLoading = false;
    notifyListeners();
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
