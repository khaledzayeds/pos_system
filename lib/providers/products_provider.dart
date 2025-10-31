import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../database/hive_service.dart';

class ProductsProvider extends ChangeNotifier {
  late Box _box;
  List<Product> _products = [];
  bool _isLoading = false;

  ProductsProvider() {
    _box = HiveService.getBox(HiveService.productsBox);
    loadProducts();
  }

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  int get productsCount => _products.length;

  void loadProducts() {
    _isLoading = true;
    notifyListeners();
    _products = _box.values.cast<Product>().toList();
    _isLoading = false;
    notifyListeners();
  }

  bool isNameDuplicate(String name, {String? excludeId}) {
    return _products.any((p) => 
      p.name.trim().toLowerCase() == name.trim().toLowerCase() && 
      p.id != excludeId
    );
  }

  bool isBarcodeDuplicate(String? barcode, {String? excludeId}) {
    if (barcode == null || barcode.isEmpty) return false;
    return _products.any((p) => 
      p.barcode?.trim() == barcode.trim() && 
      p.id != excludeId
    );
  }

  Future<Map<String, dynamic>> addProduct(Product product) async {
    try {
      if (isNameDuplicate(product.name)) {
        return {'success': false, 'message': 'هذا الاسم موجود بالفعل!'};
      }

      if (isBarcodeDuplicate(product.barcode)) {
        return {'success': false, 'message': 'الباركود هذا مستخدم بالفعل!'};
      }

      await _box.put(product.id, product);
      _products.add(product);
      notifyListeners();
      return {'success': true, 'message': 'تم إضافة المنتج بنجاح'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء الحفظ: $e'};
    }
  }

  Future<Map<String, dynamic>> updateProduct(Product product) async {
    try {
      if (isNameDuplicate(product.name, excludeId: product.id)) {
        return {'success': false, 'message': 'هذا الاسم موجود بالفعل!'};
      }

      if (isBarcodeDuplicate(product.barcode, excludeId: product.id)) {
        return {'success': false, 'message': 'الباركود هذا مستخدم بالفعل!'};
      }

      product.updatedAt = DateTime.now();
      await _box.put(product.id, product);
      int index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = product;
        notifyListeners();
      }
      return {'success': true, 'message': 'تم التعديل بنجاح'};
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء التعديل: $e'};
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      await _box.delete(id);
      _products.removeWhere((p) => p.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> updateQuantity(String id, int newQuantity) async {
    final product = getProductById(id);
    if (product != null) {
      product.quantity = newQuantity;
      product.updatedAt = DateTime.now();
      await _box.put(id, product);
      notifyListeners();
    }
  }

  String generateId() {
    return const Uuid().v4();
  }

  Product? getProductById(String id) {
    try {
      return _box.get(id);
    } catch (e) {
      return null;
    }
  }
}
