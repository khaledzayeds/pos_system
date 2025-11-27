// lib/models/invoice_item.dart
import 'package:hive/hive.dart';

@HiveType(typeId: 4) // typeId مختلف عن Invoice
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
  late int quantity;

  @HiveField(5)
  late double price;

  @HiveField(6)
  late double amount;

  @HiveField(7)
  late double costPrice; // سعر التكلفة

  InvoiceItem({
    required this.id,
    required this.invoiceId,
    required this.productId,
    this.productName,
    required this.quantity,
    required this.price,
    required this.amount,
    required this.costPrice,
  });

  double get profit => (price - costPrice) * quantity;
}
