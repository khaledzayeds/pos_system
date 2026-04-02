import 'package:hive/hive.dart';



@HiveType(typeId: 11) // ← تأكد إن الـ typeId ده مش مستخدم عندك
class Asset extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name; // اسم الأصل

  @HiveField(2)
  double cost; // التكلفة الأصلية

  @HiveField(3)
  int usefulLifeMonths; // العمر الافتراضي بالشهور

  @HiveField(4)
  DateTime purchaseDate; // تاريخ الشراء

  @HiveField(5)
  String? notes;

  @HiveField(6)
  String? category; // فئة: تجهيزات / أثاث / معدات / مركبات

  Asset({
    required this.id,
    required this.name,
    required this.cost,
    required this.usefulLifeMonths,
    required this.purchaseDate,
    this.notes,
    this.category,
  });

  // ← الإهلاك الشهري (قسط ثابت)
  double get monthlyDepreciation => cost / usefulLifeMonths;

  // ← إجمالي الإهلاك المتراكم حتى الآن
  double get accumulatedDepreciation {
    final now = DateTime.now();
    final months = (now.year - purchaseDate.year) * 12 +
        (now.month - purchaseDate.month);
    final effectiveMonths = months.clamp(0, usefulLifeMonths);
    return monthlyDepreciation * effectiveMonths;
  }

  // ← القيمة الدفترية الحالية
  double get bookValue => cost - accumulatedDepreciation;

  // ← هل الأصل اتهلك بالكامل؟
  bool get isFullyDepreciated => bookValue <= 0;

  // ← الإهلاك في فترة معينة (من/إلى)
  double depreciationInRange(DateTime from, DateTime to) {
    if (purchaseDate.isAfter(to)) return 0;

    final start = purchaseDate.isAfter(from) ? purchaseDate : from;
    final end = isFullyDepreciated
        ? purchaseDate.add(Duration(days: usefulLifeMonths * 30))
        : to;

    if (start.isAfter(end)) return 0;

    final months = (end.year - start.year) * 12 +
        (end.month - start.month);

    final effectiveMonths = months.clamp(0, usefulLifeMonths);
    return monthlyDepreciation * effectiveMonths;
  }
}
