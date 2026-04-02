import 'package:hive/hive.dart';

@HiveType(typeId: 0)
class Product extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  String? barcode;

  @HiveField(3)
  String? category;

  @HiveField(4)
  late int quantity;

  @HiveField(5)
  late double purchasePrice;

  @HiveField(6)
  late double salePrice;

  @HiveField(7)
  late double wholesalePrice;

  @HiveField(8)
  String? unit;

  @HiveField(9)
  late int minStock;

  @HiveField(10)
  String? notes;

  @HiveField(11)
  DateTime? createdAt;

  @HiveField(12)
  DateTime? updatedAt;

  @HiveField(13)
  late String type; 

  @HiveField(14)
  late bool isAutoBarcode; 

  @HiveField(15)
  String? imagePath; 

  // 🔴 الحقل الجديد للربط المالي
  @HiveField(16)
  String? linkedAccountId; 

  Product({
    required this.id,
    required this.name,
    this.barcode,
    this.category,
    required this.quantity,
    required this.purchasePrice,
    required this.salePrice,
    required this.wholesalePrice,
    this.unit,
    this.minStock = 5,
    this.notes,
    this.type = 'inventory',
    this.isAutoBarcode = false,
    this.imagePath,
    this.linkedAccountId, // 🔴 تمت إضافته هنا
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isLowStock => quantity <= minStock && quantity > 0;
  
  String get stockStatus {
    if (type != 'inventory') return 'غير مخزني';
    if (quantity == 0) return 'نفذ';
    if (isLowStock) return 'ناقص';
    return 'متوفر';
  }

  double get profitMargin => salePrice - purchasePrice;
  double get profitPercentage => purchasePrice > 0 ? (profitMargin / purchasePrice) * 100 : 0.0;
}