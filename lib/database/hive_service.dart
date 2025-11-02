import 'package:hive_flutter/hive_flutter.dart';

class HiveService {
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String suppliersBox = 'suppliers';
  static const String invoicesBox = 'invoices';
  static const String invoiceItemsBox = 'invoiceitems';
  static const String purchasesBox = 'purchases';
  static const String purchaseItemsBox = 'purchaseitems';
  static const String settingsBox = 'settings';
  static const String paymentsBox = 'payments';

  static Future<void> init() async {
    await Hive.initFlutter();
    
    // فتح كل الصناديق بشكل آمن
    try {
      if (!Hive.isBoxOpen('products')) {
        await Hive.openBox('products');
      }
      if (!Hive.isBoxOpen('customers')) {
        await Hive.openBox('customers');
      }
      if (!Hive.isBoxOpen('suppliers')) {
        await Hive.openBox('suppliers');
      }
      if (!Hive.isBoxOpen('invoices')) {
        await Hive.openBox('invoices');
      }
      if (!Hive.isBoxOpen('invoiceitems')) {
        await Hive.openBox('invoiceitems');
      }
      if (!Hive.isBoxOpen('purchases')) {
        await Hive.openBox('purchases');
      }
      if (!Hive.isBoxOpen('purchaseitems')) {
        await Hive.openBox('purchaseitems');
      }
      if (!Hive.isBoxOpen('settings')) {
        await Hive.openBox('settings');
      }
      if (!Hive.isBoxOpen('payments')) {
        await Hive.openBox('payments');
      }

    } catch (e) {
      print('Error opening Hive boxes: $e');
    }
  }

  static Box getBox(String boxName) {
    return Hive.box(boxName);
  }

  static Future<void> closeAll() async {
    await Hive.close();
  }
}
