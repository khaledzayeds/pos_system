import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../database/hive_service.dart';

class ProductsProvider extends ChangeNotifier {
  late Box _box;
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  String _searchQuery = '';
  bool _isLoading = false;

  ProductsProvider() {
    _box = HiveService.getBox(HiveService.productsBox);
    loadProducts();
  }

  // Getters
  List<Product> get products => _searchQuery.isEmpty
      ? _products
      : _filteredProducts;

  bool get isLoading => _isLoading;
  
  int get productsCount => _products.length;

  int get lowStockCount => _products.where((p) => p.isLowStock).length;
  
  int get outOfStockCount => _products.where((p) => p.quantity == 0).length;

  double get totalInventoryValue {
    return _products.fold(0, (sum, p) => sum + (p.purchasePrice * p.quantity));
  }

  double get totalExpectedProfit {
    return _products.fold(0, (sum, p) => sum + (p.profitMargin * p.quantity));
  }

  // تحميل المنتجات
  void loadProducts() {
    _isLoading = true;
    notifyListeners();

    _products = _box.values.cast<Product>().toList();
    
    _isLoading = false;
    notifyListeners();
  }

  // إضافة منتج
  Future<bool> addProduct(Product product) async {
    try {
      await _box.put(product.id, product);
      _products.add(product);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding product: $e');
      return false;
    }
  }

  // تعديل منتج
  Future<bool> updateProduct(Product product) async {
    try {
      product.updatedAt = DateTime.now();
      await _box.put(product.id, product);
      
      int index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = product;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating product: $e');
      return false;
    }
  }

  // حذف منتج
  Future<bool> deleteProduct(String id) async {
    try {
      await _box.delete(id);
      _products.removeWhere((p) => p.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting product: $e');
      return false;
    }
  }

  // البحث
  void searchProducts(String query) {
    _searchQuery = query;
    if (query.isEmpty) {
      _filteredProducts = [];
    } else {
      _filteredProducts = _products
          .where((p) =>
              p.name.toLowerCase().contains(query.toLowerCase()) ||
              (p.barcode?.contains(query) ?? false) ||
              (p.category?.toLowerCase().contains(query.toLowerCase()) ?? false))
          .toList();
    }
    notifyListeners();
  }

  // مسح البحث
  void clearSearch() {
    _searchQuery = '';
    _filteredProducts = [];
    notifyListeners();
  }

  // الحصول على منتج
  Product? getProductById(String id) {
    try {
      return _box.get(id);
    } catch (e) {
      return null;
    }
  }

  Product? getProductByBarcode(String barcode) {
    try {
      return _products.firstWhere((p) => p.barcode == barcode);
    } catch (e) {
      return null;
    }
  }

  // توليد ID
  String generateId() {
    return const Uuid().v4();
  }

  // تحديث الكمية
  Future<void> updateQuantity(String id, int newQuantity) async {
    Product? product = getProductById(id);
    if (product != null) {
      product.quantity = newQuantity;
      await updateProduct(product);
    }
  }

  // المنتجات منخفضة المخزون
  List<Product> getLowStockProducts() {
    return _products.where((p) => p.isLowStock).toList();
  }

  int getLowStockCount({int? threshold}) {
    if (threshold != null) {
      return _products.where((p) => p.quantity <= threshold).length;
    }
    return _products.where((p) => p.isLowStock).length;
  }
}
