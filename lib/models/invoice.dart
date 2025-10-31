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
  late String type; // نقدي أو آجل

  @HiveField(6)
  late double total;

  @HiveField(7)
  String? notes;

  @HiveField(8)
  late DateTime createdAt;

  Invoice({
    required this.id,
    required this.invoiceNo,
    required this.date,
    required this.customerId,
    this.customerName,
    required this.type,
    required this.total,
    this.notes,
    DateTime? createdAt,
  }) : this.createdAt = createdAt ?? DateTime.now();
}
