import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/customer.dart';
import '../database/hive_service.dart';

class CustomersProvider extends ChangeNotifier {
  late Box _box;
  List<Customer> _customers = [];
  bool _isLoading = false;

  CustomersProvider() {
    _box = HiveService.getBox(HiveService.customersBox);
    loadCustomers();
  }

  List<Customer> get customers => _customers;
  bool get isLoading => _isLoading;
  int get customersCount => _customers.length;

  void loadCustomers() {
    _isLoading = true;
    notifyListeners();
    _customers = _box.values.cast<Customer>().toList();
    _isLoading = false;
    notifyListeners();
  }

  // التحقق من تكرار الاسم
  bool isNameDuplicate(String name, {String? excludeId}) {
    return _customers.any((c) => 
      c.name.trim().toLowerCase() == name.trim().toLowerCase() && 
      c.id != excludeId
    );
  }

  // التحقق من تكرار رقم الهاتف
  bool isPhoneDuplicate(String? phone, {String? excludeId}) {
    if (phone == null || phone.isEmpty) return false;
    return _customers.any((c) => 
      c.phone?.trim() == phone.trim() && 
      c.id != excludeId
    );
  }

  Future<Map<String, dynamic>> addCustomer(Customer customer) async {
    try {
      // التحقق من تكرار الاسم
      if (isNameDuplicate(customer.name)) {
        return {'success': false, 'message': 'هذا الاسم موجود بالفعل!'};
      }

      // التحقق من تكرار رقم الهاتف
      if (isPhoneDuplicate(customer.phone)) {
        return {'success': false, 'message': 'رقم الهاتف هذا مستخدم بالفعل!'};
      }

      await _box.put(customer.id, customer);
      _customers.add(customer);
      notifyListeners();
      return {'success': true, 'message': 'تم إضافة العميل بنجاح'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء الحفظ'};
    }
  }

  Future<Map<String, dynamic>> updateCustomer(Customer customer) async {
    try {
      // التحقق من تكرار الاسم (مع استثناء العميل الحالي)
      if (isNameDuplicate(customer.name, excludeId: customer.id)) {
        return {'success': false, 'message': 'هذا الاسم موجود بالفعل!'};
      }

      // التحقق من تكرار رقم الهاتف (مع استثناء العميل الحالي)
      if (isPhoneDuplicate(customer.phone, excludeId: customer.id)) {
        return {'success': false, 'message': 'رقم الهاتف هذا مستخدم بالفعل!'};
      }

      customer.updatedAt = DateTime.now();
      await _box.put(customer.id, customer);
      int index = _customers.indexWhere((c) => c.id == customer.id);
      if (index != -1) {
        _customers[index] = customer;
        notifyListeners();
      }
      return {'success': true, 'message': 'تم التعديل بنجاح'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء التعديل'};
    }
  }

  Future<bool> deleteCustomer(String id) async {
    try {
      await _box.delete(id);
      _customers.removeWhere((c) => c.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  String generateId() {
    return const Uuid().v4();
  }

  Customer? getCustomerById(String id) {
    try {
      return _box.get(id);
    } catch (e) {
      return null;
    }
  }
}
