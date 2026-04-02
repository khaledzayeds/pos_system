// lib/providers/products_provider.dart
import 'dart:math';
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

  double get totalInventoryValue {
    return _products.fold(
      0.0,
      (sum, p) => sum + (p.quantity * p.purchasePrice),
    );
  }

  int get lowStockCount => _products.where((p) => p.isLowStock).length;
  int get outOfStockCount => _products.where((p) => p.quantity == 0).length;

  void loadProducts() {
    _isLoading = true;
    notifyListeners();

    try {
      final convertedProducts = <Product>[];

      for (var value in _box.values) {
        try {
          if (value is Product) {
            convertedProducts.add(value);
          } else if (value is Map) {
            final map = Map<String, dynamic>.from(value);
            convertedProducts.add(_mapToProduct(map));
          }
        } catch (e) {
          debugPrint('Skip product item: $e');
        }
      }

      _products = convertedProducts;
    } catch (e) {
      debugPrint('Error loading products: $e');
      _products = [];
    }

    _isLoading = false;
    notifyListeners();
  }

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
      // -------- الحقول الجديدة --------
      type: map['type']?.toString() ?? 'inventory',
      isAutoBarcode: map['isAutoBarcode'] == true || map['isAutoBarcode'] == 'true',
      linkedAccountId: map['linkedAccountId']?.toString(), // 🔴 إضافة الحقل الجديد
      imagePath: map['imagePath']?.toString(),
    );
  }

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

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return DateTime.now();
  }

  bool _isNameDuplicate(String name, [String? excludeId]) {
    return _products.any((p) =>
        p.name.trim().toLowerCase() == name.trim().toLowerCase() &&
        p.id != excludeId);
  }

  bool _isBarcodeDuplicate(String? barcode, [String? excludeId]) {
    if (barcode == null || barcode.isEmpty) return false;
    return _products.any((p) =>
        p.barcode?.trim() == barcode.trim() && p.id != excludeId);
  }

  // ----------------------------------------------------
  // دالة توليد باركود تلقائي متوافق مع نظام EAN-13 الداخلي
  // ----------------------------------------------------
  String generateAutoBarcode() {
    final random = Random();
    String newBarcode = '';
    
    // محاولة إنشاء باركود غير مكرر
    int safetyCounter = 0;
    do {
      // الأرقام التي تبدأ بـ 200 إلى 299 محجوزة للاستخدام الداخلي بالمحلات (In-Store)
      String base = '200'; 
      
      // توليد 9 أرقام عشوائية
      for (int i = 0; i < 9; i++) {
        base += random.nextInt(10).toString();
      }
      
      // حساب الرقم الأخير (Checksum) لنظام EAN-13
      int sum = 0;
      for (int i = 0; i < 12; i++) {
        int digit = int.parse(base[i]);
        sum += (i % 2 == 0) ? digit : digit * 3;
      }
      
      int checkDigit = (10 - (sum % 10)) % 10;
      newBarcode = '$base$checkDigit';
      
      safetyCounter++;
      // في حالة نادرة جدا أن الباركود مكرر، سيعيد المحاولة
    } while (_isBarcodeDuplicate(newBarcode) && safetyCounter < 10);

    return newBarcode;
  }

  Future<Map<String, dynamic>> addProduct(Product product) async {
    try {
      if (_isNameDuplicate(product.name)) {
        return {'success': false, 'message': 'اسم المنتج موجود بالفعل!'};
      }
      
      // التحقق من الباركود التلقائي
      if (product.barcode == null || product.barcode!.trim().isEmpty) {
        product.barcode = generateAutoBarcode();
        product.isAutoBarcode = true;
      } else {
        if (_isBarcodeDuplicate(product.barcode)) {
          return {'success': false, 'message': 'الباركود موجود بالفعل لمنتج آخر!'};
        }
        // لو المستخدم كتبه بنفسه يبقى مش تلقائي
        product.isAutoBarcode = false; 
      }

      await _box.put(product.id, product);
      _products.add(product);
      notifyListeners();
      return {'success': true, 'message': ''};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateProduct(Product product) async {
    try {
      if (_isNameDuplicate(product.name, product.id)) {
        return {'success': false, 'message': 'اسم المنتج موجود بالفعل!'};
      }
      
      if (product.barcode == null || product.barcode!.trim().isEmpty) {
        product.barcode = generateAutoBarcode();
        product.isAutoBarcode = true;
      } else {
        if (_isBarcodeDuplicate(product.barcode, product.id)) {
          return {'success': false, 'message': 'الباركود موجود بالفعل لمنتج آخر!'};
        }
        // لو تعدل يدويا، نغير حالته
        // ملاحظة: لو فضل زي ما هو وهو كان تلقائي، الأفضل نحتفظ بحالته، دي بتتعالج في الـ UI
      }

      product.updatedAt = DateTime.now();
      await _box.put(product.id, product);

      int index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = product;
        notifyListeners();
      }
      return {'success': true, 'message': ''};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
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

  Future<void> updatePurchasePrice(String id, double newPrice) async {
    final product = getProductById(id);
    if (product != null && newPrice >= 0) {
      product.purchasePrice = newPrice;
      product.updatedAt = DateTime.now();
      await _box.put(id, product);

      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = product;
        notifyListeners();
      }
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