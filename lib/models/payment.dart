// lib/models/payment.dart
import 'package:hive/hive.dart';

@HiveType(typeId: 5)
class Payment extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late DateTime date;

  @HiveField(2)
  late String personId; // customerId أو supplierId

  @HiveField(3)
  late String personName;

  @HiveField(4)
  late String type; // 'customer' أو 'supplier'

  @HiveField(5)
  late double amount;

  @HiveField(6)
  late String paymentMethod; // نقدي/بنك/شيك

  @HiveField(7)
  String? notes;

  @HiveField(8)
  late DateTime createdAt;

  Payment({
    required this.id,
    required this.date,
    required this.personId,
    required this.personName,
    required this.type,
    required this.amount,
    required this.paymentMethod,
    this.notes,
    DateTime? createdAt,
  }) : this.createdAt = createdAt ?? DateTime.now();
}
