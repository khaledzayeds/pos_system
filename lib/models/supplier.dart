// lib/models/supplier.dart
import 'package:hive/hive.dart';

@HiveType(typeId: 4)
class Supplier extends HiveObject {
  @HiveField(0)
  late String id; // ✅ ضروري جداً

  @HiveField(1)
  late String name;

  @HiveField(2)
  String? phone;

  @HiveField(3)
  String? email;

  @HiveField(4)
  String? address;

  @HiveField(5)
  late double balance;

  @HiveField(6)
  String? notes;

  @HiveField(7)
  late DateTime createdAt;

  @HiveField(8)
  late DateTime? updatedAt;

  Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    required this.balance,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : this.createdAt = createdAt ?? DateTime.now(),
       this.updatedAt = updatedAt ?? DateTime.now();

  String get balanceStatus {
    if (balance > 0) return 'يستحق دفع';
    if (balance == 0) return 'مدفوع';
    return 'في رصيد';
  }
}
