import 'package:hive/hive.dart';

@HiveType(typeId: 3)
class InvoiceItem extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String invoiceId;

  @HiveField(2)
  late String productId;

  @HiveField(3)
  String? productName;

  @HiveField(4)
  String? description;

  @HiveField(5)
  late int quantity;

  @HiveField(6)
  late double price;

  @HiveField(7)
  late double amount;

  @HiveField(8)
  late double costPrice; // سعر التكلفة (سعر الشراء)

  InvoiceItem({
    required this.id,
    required this.invoiceId,
    required this.productId,
    this.productName,
    this.description,
    required this.quantity,
    required this.price,
    required this.amount,
    required this.costPrice,
  });

  // حساب الربح لهذا البند
  double get profit => (price - costPrice) * quantity;
}
