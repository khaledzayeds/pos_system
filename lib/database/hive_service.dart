// lib/database/hive_service.dart

import 'package:hive_flutter/hive_flutter.dart';

import '../models/payment.dart';
import '../models/expense.dart';

class HiveService {
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String suppliersBox = 'suppliers';
  static const String invoicesBox = 'invoices';
  static const String invoiceItemsBox = 'invoiceitems';
  static const String settingsBox = 'settings';
  static const String paymentsBox = 'payments';
  static const String expensesBox = 'expenses';
  static const String boxTransactionsBox = 'box';

  static Future<void> init() async {
    await Hive.initFlutter();
    print('🔵 HiveService: Opening boxes...');

    // فتح الـ boxes العادية (بدون نوع محدد)
    if (!Hive.isBoxOpen(productsBox)) {
      await Hive.openBox(productsBox);
    }
    if (!Hive.isBoxOpen(customersBox)) {
      await Hive.openBox(customersBox);
    }
    if (!Hive.isBoxOpen(suppliersBox)) {
      await Hive.openBox(suppliersBox);
    }
    if (!Hive.isBoxOpen(invoicesBox)) {
      await Hive.openBox(invoicesBox);
    }
    if (!Hive.isBoxOpen(invoiceItemsBox)) {
      await Hive.openBox(invoiceItemsBox);
    }
    if (!Hive.isBoxOpen(settingsBox)) {
      await Hive.openBox(settingsBox);
    }

    // فتح الـ typed boxes
    if (!Hive.isBoxOpen(paymentsBox)) {
      await Hive.openBox<Payment>(paymentsBox);
      print('✅ Payments box opened');
    }

    if (!Hive.isBoxOpen(expensesBox)) {
      await Hive.openBox<Expense>(expensesBox);
      print('✅ Expenses box opened');
    }

    // Box المعاملات (كاش بوكس) عادي
    if (!Hive.isBoxOpen(boxTransactionsBox)) {
      await Hive.openBox(boxTransactionsBox);
      print('✅ Box opened (plain)');
    }

    print('✅ HiveService: All boxes ready');
  }

  static Box getBox(String name) => Hive.box(name);

  static Box<Payment> getPaymentsBox() => Hive.box<Payment>(paymentsBox);

  static Box<Expense> getExpensesBox() => Hive.box<Expense>(expensesBox);

  static Future<void> closeAll() async {
    await Hive.close();
  }
}
