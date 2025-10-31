import 'package:hive/hive.dart';

@HiveType(typeId: 4)
class Supplier extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  String? phone;

  @HiveField(3)
  String? address;

  @HiveField(4)
  late double balance;

  @HiveField(5)
  String? notes;

  @HiveField(6)
  DateTime? createdAt;

  @HiveField(7)
  DateTime? updatedAt;

  Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.balance,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : this.createdAt = createdAt ?? DateTime.now(),
        this.updatedAt = updatedAt ?? DateTime.now();

  String get balanceStatus {
    if (balance > 0) return 'لينا';
    if (balance < 0) return 'علينا';
    return 'متوازن';
  }
}
