import 'package:hive/hive.dart';

class Product extends HiveObject {
  String id;
  String name;
  String barcode;
  double purchasePrice;
  double salePrice;
  int quantity;
  String category;
  String unit;
  String? description;
  DateTime createdAt;
  DateTime updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.purchasePrice,
    required this.salePrice,
    required this.quantity,
    required this.category,
    this.unit = 'قطعة',
    this.description,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : this.createdAt = createdAt ?? DateTime.now(),
        this.updatedAt = updatedAt ?? DateTime.now();

  double get profitMargin => salePrice - purchasePrice;

  double get profitPercentage =>
      purchasePrice > 0 ? (profitMargin / purchasePrice) * 100 : 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'purchasePrice': purchasePrice,
      'salePrice': salePrice,
      'quantity': quantity,
      'category': category,
      'unit': unit,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      barcode: map['barcode'] ?? '',
      purchasePrice: (map['purchasePrice'] ?? 0).toDouble(),
      salePrice: (map['salePrice'] ?? 0).toDouble(),
      quantity: map['quantity'] ?? 0,
      category: map['category'] ?? '',
      unit: map['unit'] ?? 'قطعة',
      description: map['description'],
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null 
          ? DateTime.parse(map['updatedAt']) 
          : DateTime.now(),
    );
  }
}
