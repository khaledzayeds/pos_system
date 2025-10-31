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
  late double wholesalePrice; // سعر الجملة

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
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : this.createdAt = createdAt ?? DateTime.now(),
        this.updatedAt = updatedAt ?? DateTime.now();

  bool get isLowStock => quantity <= minStock && quantity > 0;
  
  String get stockStatus {
    if (quantity == 0) return 'نفذ';
    if (isLowStock) return 'ناقص';
    return 'متوفر';
  }
}
