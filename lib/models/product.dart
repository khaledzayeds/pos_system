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
  late double purchasePrice;

  @HiveField(4)
  late double salePrice;

  @HiveField(5)
  double? wholesalePrice;

  @HiveField(6)
  late int quantity;

  @HiveField(7)
  String? category;

  @HiveField(8)
  String? unit;

  @HiveField(9)
  int? minQuantity;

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
    required this.purchasePrice,
    required this.salePrice,
    this.wholesalePrice,
    required this.quantity,
    this.category,
    this.unit = 'قطعة',
    this.minQuantity,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : this.createdAt = createdAt ?? DateTime.now(),
        this.updatedAt = updatedAt ?? DateTime.now();

  double get profitMargin => salePrice - purchasePrice;
  double get profitPercentage =>
      purchasePrice > 0 ? (profitMargin / purchasePrice) * 100 : 0;
  bool get isLowStock => minQuantity != null && quantity <= minQuantity!;
  String get stockStatus {
    if (quantity == 0) return 'نفذ';
    if (isLowStock) return 'منخفض';
    return 'متوفر';
  }
}
