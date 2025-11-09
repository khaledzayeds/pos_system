// lib/database/hive_service.dart
import 'package:hive_flutter/hive_flutter.dart';

// Typed box we need (payments)
import '../models/expense.dart';
import '../models/payment.dart';

class HiveService {
  // أسماء الصناديق
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String suppliersBox = 'suppliers';
  static const String invoicesBox = 'invoices';
  static const String invoiceItemsBox = 'invoiceitems';
  static const String purchasesBox = 'purchases';
  static const String purchaseItemsBox = 'purchaseitems';
  static const String settingsBox = 'settings';
  static const String paymentsBox = 'payments'; // Typed: Payment
  static const String expensesBox = 'expenses'; // Typed: Expense


  // التهيئة وفتح الصناديق
  static Future<void> init() async {
    await Hive.initFlutter();

    // افتح الصناديق غير المTyped
    await _openBoxSafe(productsBox);
    await _openBoxSafe(customersBox);
    await _openBoxSafe(suppliersBox);
    await _openBoxSafe(invoicesBox);
    await _openBoxSafe(invoiceItemsBox);
    await _openBoxSafe(purchasesBox);
    await _openBoxSafe(purchaseItemsBox);
    await _openBoxSafe(settingsBox);
    await Hive.openBox<Expense>('expenses');



    // افتح صندوق المدفوعات كTyped (يتطلب تسجيل PaymentAdapter مسبقاً)
    await _openTypedBoxSafe<Payment>(paymentsBox);

  }

  // فتح صندوق ديناميكي بأمان
  static Future<void> _openBoxSafe(String name) async {
    if (!Hive.isBoxOpen(name)) {
      await Hive.openBox(name);
    }
  }

  // فتح صندوق Typed بأمان
  static Future<void> _openTypedBoxSafe<T>(String name) async {
    if (!Hive.isBoxOpen(name)) {
      await Hive.openBox<T>(name);
    }
  }

  // وصول عام للصناديق غير المTyped
  static Box getBox(String name) => Hive.box(name);

  // وصول Typed لصندوق المدفوعات
  static Box<Payment> getPaymentsBox() => Hive.box<Payment>(paymentsBox);

  // التأكد من أن الصندوق مفتوح (ديناميكي)
  static Future<void> ensureOpen(String name) => _openBoxSafe(name);

  // إغلاق جميع الصناديق
  static Future<void> closeAll() async {
    await Hive.close();
  }

  // ضغط صندوق لتقليل الحجم (اختياري)
  static Future<void> compact(String name) async {
    if (Hive.isBoxOpen(name)) {
      await Hive.box(name).compact();
    }
  }
}
