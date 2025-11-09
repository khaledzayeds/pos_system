// lib/models/expense.dart
import 'package:hive/hive.dart';

@HiveType(typeId: 8)
class Expense extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late DateTime date;

  @HiveField(2)
  late String category; // كهرباء، إيجار، رواتب...

  @HiveField(3)
  late double amount;

  @HiveField(4)
  String? note;

  @HiveField(5)
  late DateTime createdAt;

  Expense({
    required this.id,
    required this.date,
    required this.category,
    required this.amount,
    this.note,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
