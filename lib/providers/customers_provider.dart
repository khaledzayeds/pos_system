import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/customer.dart';
import '../database/hive_service.dart';

class CustomersProvider extends ChangeNotifier {
  late Box box;
  List<Customer> _customers = [];
  bool _isLoading = false;

  CustomersProvider() {
    box = HiveService.getBox(HiveService.customersBox);
    loadCustomers();
  }

  List<Customer> get customers => _customers;
  bool get isLoading => _isLoading;
  int get customersCount => _customers.length;

  // ✅ معالجة التحويل من JSON إلى Customer Objects
  void loadCustomers() {
    _isLoading = true;
    notifyListeners();

    try {
      final convertedCustomers = <Customer>[];

      for (var value in box.values) {
        try {
          if (value is Customer) {
            convertedCustomers.add(value);
          } else if (value is Map) {
            final map = Map<String, dynamic>.from(value as Map);
            convertedCustomers.add(_mapToCustomer(map));
          }
        } catch (e) {
          print('⚠️ Skip customer item: $e');
        }
      }

      _customers = convertedCustomers;
      print('✅ Loaded ${_customers.length} customers');
    } catch (e) {
      print('❌ Error loading customers: $e');
      _customers = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  // ✅ تحويل Map إلى Customer
  static Customer _mapToCustomer(Map<String, dynamic> map) {
    return Customer(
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

  // ✅ دوال مساعدة للتحويل الآمن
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
    return _customers.any((c) =>
        c.name.trim().toLowerCase() == name.trim().toLowerCase() &&
        c.id != excludeId);
  }

  bool isPhoneDuplicate(String? phone, {String? excludeId}) {
    if (phone == null || phone.isEmpty) return false;
    return _customers.any((c) =>
        c.phone?.trim() == phone.trim() && c.id != excludeId);
  }

  Future<Map<String, dynamic>> addCustomer(Customer customer) async {
    try {
      if (isNameDuplicate(customer.name)) {
        return {'success': false, 'message': 'Customer name already exists!'};
      }
      if (isPhoneDuplicate(customer.phone)) {
        return {'success': false, 'message': 'Phone number already exists!'};
      }

      await box.put(customer.id, customer);
      _customers.add(customer);
      notifyListeners();
      return {'success': true, 'message': ''};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }

  Future<Map<String, dynamic>> updateCustomer(Customer customer) async {
    try {
      if (isNameDuplicate(customer.name, excludeId: customer.id)) {
        return {'success': false, 'message': 'Customer name already exists!'};
      }
      if (isPhoneDuplicate(customer.phone, excludeId: customer.id)) {
        return {'success': false, 'message': 'Phone number already exists!'};
      }

      customer.updatedAt = DateTime.now();
      await box.put(customer.id, customer);

      int index = _customers.indexWhere((c) => c.id == customer.id);
      if (index != -1) {
        _customers[index] = customer;
      }
      notifyListeners();
      return {'success': true, 'message': ''};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }

  Future<bool> deleteCustomer(String id) async {
    try {
      await box.delete(id);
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
      return box.get(id);
    } catch (e) {
      return null;
    }
  }

  Future<void> updateCustomerBalance(String customerId, double newBalance) async {
    try {
      final customer = box.get(customerId);
      if (customer != null) {
        customer.balance = newBalance;
        customer.updatedAt = DateTime.now();
        await box.put(customerId, customer);

        int index = _customers.indexWhere((c) => c.id == customerId);
        if (index != -1) {
          _customers[index] = customer;
        }
        notifyListeners();
      }
    } catch (e) {
      print('Error updating customer balance: $e');
    }
  }
}
