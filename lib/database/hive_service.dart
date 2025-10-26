import 'package:hive_flutter/hive_flutter.dart';

class HiveService {
  // أسماء الـBoxes
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String suppliersBox = 'suppliers';
  static const String invoicesBox = 'invoices';
  static const String invoiceItemsBox = 'invoice_items';
  static const String settingsBox = 'settings';

  // تهيئة Hive
  static Future<void> init() async {
    await Hive.initFlutter();
    
    // فتح الـBoxes
    await Hive.openBox(productsBox);
    await Hive.openBox(customersBox);
    await Hive.openBox(suppliersBox);
    await Hive.openBox(invoicesBox);
    await Hive.openBox(invoiceItemsBox);
    await Hive.openBox(settingsBox);
  }

  // الحصول على Box معين
  static Box getBox(String boxName) {
    return Hive.box(boxName);
  }

  // إغلاق كل الـBoxes
  static Future<void> closeAll() async {
    await Hive.close();
  }
}
