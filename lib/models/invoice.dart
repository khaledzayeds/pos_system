// lib/models/invoice.dart
import 'package:hive/hive.dart';

@HiveType(typeId: 2)
class Invoice extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late int invoiceNo;

  @HiveField(2)
  late DateTime date;

  @HiveField(3)
  late String customerId;

  @HiveField(4)
  String? customerName;

  @HiveField(5)
  late String type; // نقدي/آجل/مرتجع

  @HiveField(6)
  late double subtotal;

  @HiveField(7)
  late double discount;

  @HiveField(8)
  late double tax;

  @HiveField(9)
  late double total;

  @HiveField(10)
  String? notes;

  @HiveField(11)
  late DateTime createdAt;

  Invoice({
    required this.id,
    required this.invoiceNo,
    required this.date,
    required this.customerId,
    this.customerName,
    required this.type,
    required this.subtotal,
    this.discount = 0,
    this.tax = 0,
    required this.total,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
