import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../database/hive_service.dart';

class ProductsProvider extends ChangeNotifier {
  late Box box;
  List<Product> _products = [];
  bool _isLoading = false;

  ProductsProvider() {
    box = HiveService.getBox(HiveService.productsBox);
    loadProducts();
  }

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  int get productsCount => _products.length;

  // ✅ معالجة التحويل من JSON إلى Product Objects
  void loadProducts() {
    _isLoading = true;
    notifyListeners();
    
    try {
      final convertedProducts = <Product>[];
      
      for (var value in box.values) {
        try {
          if (value is Product) {
            convertedProducts.add(value);
          } else if (value is Map) {
            // ✅ تحويل آمن من dynamic Map
            final map = Map<String, dynamic>.from(value as Map);
            convertedProducts.add(_mapToProduct(map));
          }
        } catch (e) {
          print('⚠️ Skip product item: $e');
        }
      }
      
      _products = convertedProducts;
      print('✅ Loaded ${_products.length} products');
    } catch (e) {
      print('❌ Error loading products: $e');
      _products = [];
    }
    
    _isLoading = false;
    notifyListeners();
  }

  // ✅ تحويل Map إلى Product بشكل آمن
  static Product _mapToProduct(Map<String, dynamic> map) {
    return Product(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      barcode: map['barcode']?.toString(),
      category: map['category']?.toString(),
      quantity: _toInt(map['quantity']),
      purchasePrice: _toDouble(map['purchasePrice']),
      salePrice: _toDouble(map['salePrice']),
      wholesalePrice: _toDouble(map['wholesalePrice']),
      unit: map['unit']?.toString(),
      minStock: _toInt(map['minStock'], defaultValue: 5),
      notes: map['notes']?.toString(),
      createdAt: _toDateTime(map['createdAt']),
      updatedAt: _toDateTime(map['updatedAt']),
    );
  }

  // ✅ دوال مساعدة للتحويل الآمن
  static int _toInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  static double _toDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? defaultValue;
    return defaultValue;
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
    return _products.any((p) =>
        p.name.trim().toLowerCase() == name.trim().toLowerCase() &&
        p.id != excludeId);
  }

  bool isBarcodeDuplicate(String? barcode, {String? excludeId}) {
    if (barcode == null || barcode.isEmpty) return false;
    return _products.any((p) =>
        p.barcode?.trim() == barcode.trim() && p.id != excludeId);
  }

  Future<Map<String, dynamic>> addProduct(Product product) async {
    try {
      if (isNameDuplicate(product.name)) {
        return {'success': false, 'message': 'Product name already exists!'};
      }
      if (isBarcodeDuplicate(product.barcode)) {
        return {'success': false, 'message': 'Barcode already exists!'};
      }

      await box.put(product.id, product);
      _products.add(product);
      notifyListeners();
      return {'success': true, 'message': ''};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }

  Future<Map<String, dynamic>> updateProduct(Product product) async {
    try {
      if (isNameDuplicate(product.name, excludeId: product.id)) {
        return {'success': false, 'message': 'Product name already exists!'};
      }
      if (isBarcodeDuplicate(product.barcode, excludeId: product.id)) {
        return {'success': false, 'message': 'Barcode already exists!'};
      }

      product.updatedAt = DateTime.now();
      await box.put(product.id, product);

      int index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = product;
      }
      notifyListeners();
      return {'success': true, 'message': ''};
    } catch (e) {
      return {'success': false, 'message': '$e'};
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      await box.delete(id);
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
      await box.put(id, product);
      notifyListeners();
    }
  }

  String generateId() {
    return const Uuid().v4();
  }

  Product? getProductById(String id) {
    try {
      return box.get(id);
    } catch (e) {
      return null;
    }
  }
}
