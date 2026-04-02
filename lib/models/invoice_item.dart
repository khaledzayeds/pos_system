import 'package:hive/hive.dart';

// تأكد إنك عامل generate للـ adapter لو بتستخدم build_runner
// أو لو بتكتب الـ adapter يدوي زي ما إحنا بنعمل، الكود ده كفاية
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
  late int quantity;

  @HiveField(5)
  late double price;

  @HiveField(6)
  late double amount;

  @HiveField(7)
  late double costPrice;

  @HiveField(8)
  String? description; // ✅ تم إضافة الحقل هنا

  InvoiceItem({
    required this.id,
    required this.invoiceId,
    required this.productId,
    this.productName,
    required this.quantity,
    required this.price,
    required this.amount,
    required this.costPrice,
    this.description, // ✅
  });

  double get profit => (price - costPrice) * quantity;
}
